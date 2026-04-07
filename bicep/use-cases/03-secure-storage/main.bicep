// ── Use Case 3: PBMM-Compliant Secure Data Storage ───────────────────────────
// Azure Storage Account with CMK encryption, private endpoint, public
// access disabled, geo-redundant storage, blob soft-delete, and full audit logs.
//
// PBMM controls addressed: SC-28, SC-8, SA-9, CP-9, AU-12, AC-4
//
// Deploy:
//   az group create -n pbmm-storage-rg -l canadacentral
//   az deployment group create -g pbmm-storage-rg \
//     --template-file bicep/use-cases/03-secure-storage/main.bicep \
//     --parameters storageAccountName=pbmmdata001
targetScope = 'resourceGroup'

// ── Parameters ───────────────────────────────────────────────────────────────
@description('Storage account name (3–24 lowercase alphanumeric). Must be globally unique.')
@minLength(3)
@maxLength(24)
param storageAccountName string

@description('Azure region — must be Canadian for PBMM SA-9 data residency.')
@allowed(['canadacentral', 'canadaeast'])
param location string = 'canadacentral'

@description('Full resource ID of an existing Log Analytics workspace. Leave empty to create one.')
param existingLogAnalyticsWorkspaceId string = ''

@description('Resource tags.')
param tags object = {
  compliance: 'PBMM'
  environment: 'production'
  deployedBy: 'pbmm-use-case-03'
}

// ── Variables ─────────────────────────────────────────────────────────────────
var suffix = uniqueString(resourceGroup().id)
var kvName = take('pbmm-st-kv-${suffix}', 24)
var vnetName = 'pbmm-storage-vnet'
var lawName = 'pbmm-storage-law'
var useExistingLaw = !empty(existingLogAnalyticsWorkspaceId)

// ── Log Analytics ─────────────────────────────────────────────────────────────
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = if (!useExistingLaw) {
  name: lawName
  location: location
  tags: tags
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 365
    features: { disableLocalAuth: true }
  }
}

var lawId = useExistingLaw ? existingLogAnalyticsWorkspaceId : logAnalytics.id

// ── Virtual Network ───────────────────────────────────────────────────────────
resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.1.0.0/16'] }
    subnets: [
      {
        name: 'private-endpoints-subnet'
        properties: {
          addressPrefix: '10.1.0.0/24'
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

// ── Key Vault for Storage CMK ─────────────────────────────────────────────────
// PBMM SC-12, SC-28: customer-managed key for storage encryption.
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: kvName
  location: location
  tags: tags
  properties: {
    sku: { family: 'A', name: 'standard' }
    tenantId: tenant().tenantId
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    publicNetworkAccess: 'Enabled'   // Required for Storage CMK setup
    networkAcls: {
      defaultAction: 'Allow'
      bypass: 'AzureServices'
    }
  }
}

// CMK for storage encryption
resource storageKey 'Microsoft.KeyVault/vaults/keys@2023-07-01' = {
  parent: keyVault
  name: 'storage-encryption-key'
  properties: {
    kty: 'RSA'
    keySize: 4096
    keyOps: ['encrypt', 'decrypt', 'wrapKey', 'unwrapKey']
    attributes: { enabled: true, exportable: false }
    rotationPolicy: {
      lifetimeActions: [
        { trigger: { timeAfterCreate: 'P1Y' }, action: { type: 'Rotate' } }
        { trigger: { timeBeforeExpiry: 'P30D' }, action: { type: 'Notify' } }
      ]
      attributes: { expiryTime: 'P2Y' }
    }
  }
}

// ── Storage Account ───────────────────────────────────────────────────────────
// PBMM SC-8: HTTPS only, TLS 1.2.
// PBMM SC-28: CMK encryption.
// PBMM SA-9: Canada region only.
// PBMM AC-4: public access disabled, private endpoint only.
resource storageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageAccountName
  location: location
  tags: tags
  kind: 'StorageV2'
  sku: { name: 'Standard_GRS' } // PBMM CP-9: geo-redundant storage
  properties: {
    supportsHttpsTrafficOnly: true           // PBMM SC-8: HTTP traffic rejected
    minimumTlsVersion: 'TLS1_2'             // PBMM SC-8
    allowBlobPublicAccess: false             // PBMM AC-4: no anonymous access
    allowSharedKeyAccess: false             // PBMM IA-2: AAD auth only, no account keys
    publicNetworkAccess: 'Disabled'         // PBMM AC-4: private endpoint only
    accessTier: 'Hot'
    defaultToOAuthAuthentication: true
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      ipRules: []
      virtualNetworkRules: []
    }
    encryption: {
      requireInfrastructureEncryption: true  // PBMM SC-28: double encryption
      keySource: 'Microsoft.Keyvault'
      keyvaultproperties: {
        keyname: storageKey.name
        keyvaulturi: keyVault.properties.vaultUri
        keyversion: '' // Empty = use latest version automatically
      }
      services: {
        blob: { enabled: true, keyType: 'Account' }
        file: { enabled: true, keyType: 'Account' }
        table: { enabled: true, keyType: 'Account' }
        queue: { enabled: true, keyType: 'Account' }
      }
    }
  }
  identity: { type: 'SystemAssigned' }
}

// RBAC: Storage Account identity → Key Vault Crypto Service Encryption User
var kvCryptoServiceRole = 'e147488a-f6f5-4113-8e2d-b22465e65bf6'
resource storageKvRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, storageAccount.id, kvCryptoServiceRole)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', kvCryptoServiceRole)
    principalId: storageAccount.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// Blob service properties — soft delete (PBMM CP-9)
resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storageAccount
  name: 'default'
  properties: {
    deleteRetentionPolicy: {
      enabled: true
      days: 30 // PBMM CP-9: 30-day blob soft delete
    }
    containerDeleteRetentionPolicy: {
      enabled: true
      days: 30
    }
    changeFeed: {
      enabled: true // Audit trail for blob operations (AU-12)
      retentionInDays: 365
    }
    isVersioningEnabled: true // Point-in-time restore capability
    restorePolicy: {
      enabled: true
      days: 7
    }
  }
}

// Storage → Log Analytics diagnostic settings (PBMM AU-12)
resource storageDiag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'pbmm-diag'
  scope: storageAccount
  properties: {
    workspaceId: lawId
    metrics: [
      { category: 'Transaction', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
  }
}

resource blobDiag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'pbmm-blob-diag'
  scope: blobService
  properties: {
    workspaceId: lawId
    logs: [
      { category: 'StorageRead', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'StorageWrite', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'StorageDelete', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
  }
}

// ── Private Endpoint for blob ─────────────────────────────────────────────────
// PBMM AC-4: all blob traffic routes through private link; public access disabled.
resource storagePe 'Microsoft.Network/privateEndpoints@2023-11-01' = {
  name: '${storageAccountName}-blob-pe'
  location: location
  tags: tags
  properties: {
    subnet: { id: '${vnet.id}/subnets/private-endpoints-subnet' }
    privateLinkServiceConnections: [
      {
        name: '${storageAccountName}-blob-plsc'
        properties: {
          privateLinkServiceId: storageAccount.id
          groupIds: ['blob']
        }
      }
    ]
  }
}

resource storageDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.blob.${environment().suffixes.storage}'
  location: 'global'
  tags: tags
}

resource storageDnsLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: storageDnsZone
  name: '${vnetName}-storage-link'
  location: 'global'
  properties: { virtualNetwork: { id: vnet.id }, registrationEnabled: false }
}

resource storageDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-11-01' = {
  parent: storagePe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [{ name: 'blob', properties: { privateDnsZoneId: storageDnsZone.id } }]
  }
}

// ── Outputs ───────────────────────────────────────────────────────────────────
output storageAccountName string = storageAccount.name
output storageAccountId string = storageAccount.id
output keyVaultName string = keyVault.name
output logAnalyticsWorkspaceId string = lawId
output privateEndpointId string = storagePe.id
