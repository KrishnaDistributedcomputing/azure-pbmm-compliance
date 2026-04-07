// ── Use Case 1: PBMM-Compliant Government Web Portal ─────────────────────────
// App Service + Azure SQL + Key Vault, all on private endpoints in a secured VNet.
//
// PBMM controls addressed: SC-8, SC-28, AC-4, AU-2, AU-12, SI-4, IA-2, SA-9
//
// Deploy:
//   az group create -n pbmm-portal-rg -l canadacentral
//   az deployment group create -g pbmm-portal-rg \
//     --template-file bicep/use-cases/01-gov-web-portal/main.bicep \
//     --parameters appName=myportal sqlAadAdminLogin=admin@contoso.com \
//                  sqlAadAdminObjectId=<entra-object-id>
targetScope = 'resourceGroup'

// ── Parameters ───────────────────────────────────────────────────────────────
@description('Base name for all resources (3–15 alphanumeric characters).')
@minLength(3)
@maxLength(15)
param appName string

@description('Azure region. Must be a Canadian region to satisfy PBMM SA-9 data residency.')
@allowed(['canadacentral', 'canadaeast'])
param location string = 'canadacentral'

@description('Entra ID (AAD) login name for the SQL administrator (UPN or group display name).')
param sqlAadAdminLogin string

@description('Entra ID object ID of the SQL administrator user or group.')
param sqlAadAdminObjectId string

@description('Full resource ID of an existing Log Analytics workspace. Leave empty to create a new one.')
param existingLogAnalyticsWorkspaceId string = ''

@description('Resource tags applied to all resources.')
param tags object = {
  compliance: 'PBMM'
  environment: 'production'
  deployedBy: 'pbmm-use-case-01'
}

// ── Variables ─────────────────────────────────────────────────────────────────
var suffix = uniqueString(resourceGroup().id)
var vnetName = '${appName}-vnet'
var kvName = take('${appName}-kv-${suffix}', 24)
var appPlanName = '${appName}-asp'
var appServiceName = '${appName}-app'
var sqlServerName = take('${appName}-sql-${suffix}', 63)
var sqlDbName = '${appName}-db'
var lawName = '${appName}-law'
var useExistingLaw = !empty(existingLogAnalyticsWorkspaceId)

// ── Log Analytics Workspace ───────────────────────────────────────────────────
// PBMM AU-2, AU-12: 365-day audit log retention; local auth disabled (AAD only).
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = if (!useExistingLaw) {
  name: lawName
  location: location
  tags: tags
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 365
    features: {
      disableLocalAuth: true // Force AAD-only queries (PBMM IA-2)
    }
  }
}

var lawId = useExistingLaw ? existingLogAnalyticsWorkspaceId : logAnalytics.id

// ── Network Security Groups ───────────────────────────────────────────────────
// PBMM AC-4, SC-7: restrict traffic between subnets and from internet.
resource nsgApp 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: '${vnetName}-app-nsg'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowHTTPS-inbound'
        properties: {
          priority: 100
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '443'
          description: 'PBMM SC-8: HTTPS only — HTTP is denied below'
        }
      }
      {
        name: 'DenyHTTP-inbound'
        properties: {
          priority: 110
          protocol: 'Tcp'
          access: 'Deny'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '80'
          description: 'PBMM SC-8: block cleartext HTTP'
        }
      }
    ]
  }
}

resource nsgPrivate 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: '${vnetName}-pe-nsg'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'DenyInternetInbound'
        properties: {
          priority: 100
          protocol: '*'
          access: 'Deny'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          description: 'PBMM AC-4: private endpoints subnet — no direct internet access'
        }
      }
    ]
  }
}

// ── Virtual Network ───────────────────────────────────────────────────────────
resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.0.0.0/16'] }
    subnets: [
      {
        name: 'app-integration-subnet'
        properties: {
          addressPrefix: '10.0.1.0/24'
          networkSecurityGroup: { id: nsgApp.id }
          delegations: [
            {
              name: 'webapp-delegation'
              properties: { serviceName: 'Microsoft.Web/serverFarms' }
            }
          ]
        }
      }
      {
        name: 'private-endpoints-subnet'
        properties: {
          addressPrefix: '10.0.2.0/24'
          networkSecurityGroup: { id: nsgPrivate.id }
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

// ── Key Vault ─────────────────────────────────────────────────────────────────
// PBMM SC-12, SC-28: RBAC auth, soft delete 90 days, purge protection, private endpoint.
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: kvName
  location: location
  tags: tags
  properties: {
    sku: { family: 'A', name: 'standard' }
    tenantId: tenant().tenantId
    enableRbacAuthorization: true       // PBMM: RBAC model; access policies disabled
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true         // PBMM SC-12: keys/secrets cannot be permanently deleted
    publicNetworkAccess: 'Disabled'     // Accessible only via private endpoint
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
      ipRules: []
      virtualNetworkRules: []
    }
  }
}

// Key Vault → Log Analytics diagnostic settings (PBMM AU-12)
resource kvDiag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'pbmm-diag'
  scope: keyVault
  properties: {
    workspaceId: lawId
    logs: [
      { categoryGroup: 'allLogs', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
    metrics: [
      { category: 'AllMetrics', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
  }
}

// Private endpoint for Key Vault
resource kvPe 'Microsoft.Network/privateEndpoints@2023-11-01' = {
  name: '${kvName}-pe'
  location: location
  tags: tags
  properties: {
    subnet: { id: '${vnet.id}/subnets/private-endpoints-subnet' }
    privateLinkServiceConnections: [
      {
        name: '${kvName}-plsc'
        properties: {
          privateLinkServiceId: keyVault.id
          groupIds: ['vault']
        }
      }
    ]
  }
}

resource kvDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.vaultcore.azure.net'
  location: 'global'
  tags: tags
}

resource kvDnsLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: kvDnsZone
  name: '${vnetName}-kv-link'
  location: 'global'
  properties: { virtualNetwork: { id: vnet.id }, registrationEnabled: false }
}

resource kvDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-11-01' = {
  parent: kvPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [{ name: 'vaultcore', properties: { privateDnsZoneId: kvDnsZone.id } }]
  }
}

// ── App Service Plan ──────────────────────────────────────────────────────────
resource appPlan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: appPlanName
  location: location
  tags: tags
  sku: { name: 'P1v3', tier: 'PremiumV3' }
  kind: 'linux'
  properties: { reserved: true }
}

// ── App Service ────────────────────────────────────────────────────────────────
// PBMM SC-8: HTTPS only, TLS 1.2, FTPS/remote debug disabled.
// PBMM IA-5: system-assigned managed identity — no stored credentials.
resource appService 'Microsoft.Web/sites@2023-12-01' = {
  name: appServiceName
  location: location
  tags: tags
  kind: 'app,linux'
  identity: { type: 'SystemAssigned' }
  properties: {
    serverFarmId: appPlan.id
    httpsOnly: true
    virtualNetworkSubnetId: '${vnet.id}/subnets/app-integration-subnet'
    siteConfig: {
      linuxFxVersion: 'DOTNETCORE|9.0'
      minTlsVersion: '1.2'          // PBMM SC-8
      ftpsState: 'Disabled'         // No unencrypted file transfers
      http20Enabled: true
      alwaysOn: true
      remoteDebuggingEnabled: false  // PBMM CM-7: disable unnecessary functions
      requestTracingEnabled: true
      detailedErrorLoggingEnabled: true
      httpLoggingEnabled: true
    }
    publicNetworkAccess: 'Disabled'   // Route through Front Door / private endpoint
  }
}

// App Service → Log Analytics (PBMM AU-12)
resource appDiag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'pbmm-diag'
  scope: appService
  properties: {
    workspaceId: lawId
    logs: [
      { category: 'AppServiceHTTPLogs', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'AppServiceConsoleLogs', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'AppServiceAppLogs', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'AppServiceAuditLogs', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
  }
}

// RBAC: App Service managed identity → Key Vault Secrets User
var kvSecretsUserRole = '4633458b-17de-408a-b874-0445c86b69e6'
resource kvRbacApp 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, appService.id, kvSecretsUserRole)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', kvSecretsUserRole)
    principalId: appService.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// ── SQL Server (AAD-only authentication) ─────────────────────────────────────
// PBMM IA-2: no local SQL passwords; Azure AD authentication only.
// PBMM SC-8: TLS 1.2 minimum.
resource sqlServer 'Microsoft.Sql/servers@2023-08-01-preview' = {
  name: sqlServerName
  location: location
  tags: tags
  properties: {
    administrators: {
      administratorType: 'ActiveDirectory'
      login: sqlAadAdminLogin
      sid: sqlAadAdminObjectId
      tenantId: tenant().tenantId
      azureADOnlyAuthentication: true   // PBMM IA-2: no local SQL passwords
    }
    minimalTlsVersion: '1.2'            // PBMM SC-8
    publicNetworkAccess: 'Disabled'     // Private endpoint only
  }
}

// SQL auditing → Log Analytics (PBMM AU-2, AU-12)
resource sqlAudit 'Microsoft.Sql/servers/auditingSettings@2023-08-01-preview' = {
  parent: sqlServer
  name: 'default'
  properties: {
    state: 'Enabled'
    isAzureMonitorTargetEnabled: true
    retentionDays: 365
    auditActionsAndGroups: [
      'SUCCESSFUL_DATABASE_AUTHENTICATION_GROUP'
      'FAILED_DATABASE_AUTHENTICATION_GROUP'
      'BATCH_COMPLETED_GROUP'
    ]
  }
}

// SQL Advanced Threat Protection (PBMM SI-4)
resource sqlAtp 'Microsoft.Sql/servers/advancedThreatProtectionSettings@2023-08-01-preview' = {
  parent: sqlServer
  name: 'Default'
  properties: { state: 'Enabled' }
}

// ── SQL Database ──────────────────────────────────────────────────────────────
resource sqlDb 'Microsoft.Sql/servers/databases@2023-08-01-preview' = {
  parent: sqlServer
  name: sqlDbName
  location: location
  tags: tags
  sku: { name: 'S2', tier: 'Standard' }
  properties: {
    requestedBackupStorageRedundancy: 'GeoZone' // PBMM CP-9: geo-redundant backups
    collation: 'SQL_Latin1_General_CP1_CI_AS'
  }
}

// Transparent Data Encryption (PBMM SC-28)
resource sqlTde 'Microsoft.Sql/servers/databases/transparentDataEncryption@2023-08-01-preview' = {
  parent: sqlDb
  name: 'current'
  properties: { state: 'Enabled' }
}

// Private endpoint for SQL
resource sqlPe 'Microsoft.Network/privateEndpoints@2023-11-01' = {
  name: '${sqlServerName}-pe'
  location: location
  tags: tags
  properties: {
    subnet: { id: '${vnet.id}/subnets/private-endpoints-subnet' }
    privateLinkServiceConnections: [
      {
        name: '${sqlServerName}-plsc'
        properties: {
          privateLinkServiceId: sqlServer.id
          groupIds: ['sqlServer']
        }
      }
    ]
  }
}

resource sqlDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink${environment().suffixes.sqlServerHostname}'
  location: 'global'
  tags: tags
}

resource sqlDnsLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: sqlDnsZone
  name: '${vnetName}-sql-link'
  location: 'global'
  properties: { virtualNetwork: { id: vnet.id }, registrationEnabled: false }
}

resource sqlDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-11-01' = {
  parent: sqlPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [{ name: 'sqlserver', properties: { privateDnsZoneId: sqlDnsZone.id } }]
  }
}

// ── Outputs ───────────────────────────────────────────────────────────────────
@description('Default App Service hostname.')
output appServiceUrl string = 'https://${appService.properties.defaultHostName}'

@description('Key Vault name (for adding secrets post-deploy).')
output keyVaultName string = keyVault.name

@description('SQL Server fully-qualified domain name.')
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName

@description('Log Analytics workspace resource ID.')
output logAnalyticsWorkspaceId string = lawId
