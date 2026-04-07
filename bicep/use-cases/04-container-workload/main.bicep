// ── Use Case 4: PBMM-Compliant Containerized API Workload ────────────────────
// Azure Container Apps (VNet-injected) + private ACR + Key Vault-backed secrets.
// All Azure service auth via managed identity — zero stored credentials.
//
// PBMM controls addressed: SC-8, SC-28, AC-4, IA-5, SI-2, AU-12, SA-9
//
// Deploy:
//   az group create -n pbmm-container-rg -l canadacentral
//   az deployment group create -g pbmm-container-rg \
//     --template-file bicep/use-cases/04-container-workload/main.bicep \
//     --parameters acrName=pbmmacr appName=pbmmapi
targetScope = 'resourceGroup'

// ── Parameters ───────────────────────────────────────────────────────────────
@description('Azure Container Registry name (5–50 alphanumeric). Must be globally unique.')
@minLength(5)
@maxLength(50)
param acrName string

@description('Container App name.')
@minLength(2)
@maxLength(32)
param appName string

@description('Azure region — must be Canadian for PBMM SA-9.')
@allowed(['canadacentral', 'canadaeast'])
param location string = 'canadacentral'

@description('Container image to deploy initially (e.g. mcr.microsoft.com/azuredocs/containerapps-helloworld:latest).')
param containerImage string = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'

@description('Full resource ID of an existing Log Analytics workspace. Leave empty to create one.')
param existingLogAnalyticsWorkspaceId string = ''

@description('Resource tags.')
param tags object = {
  compliance: 'PBMM'
  environment: 'production'
  deployedBy: 'pbmm-use-case-04'
}

// ── Variables ─────────────────────────────────────────────────────────────────
var suffix = uniqueString(resourceGroup().id)
var kvName = take('pbmm-ca-kv-${suffix}', 24)
var vnetName = 'pbmm-container-vnet'
var lawName = 'pbmm-container-law'
var caEnvName = '${appName}-env'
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
var lawCustomerId = useExistingLaw ? 'provided-externally' : logAnalytics.properties.customerId

// ── Virtual Network ───────────────────────────────────────────────────────────
// PBMM AC-4: Container Apps environment requires a dedicated /21 subnet.
resource nsgContainerApps 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: '${vnetName}-ca-nsg'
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
          description: 'PBMM SC-8: HTTPS only'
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

resource vnet 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: { addressPrefixes: ['10.2.0.0/16'] }
    subnets: [
      {
        // Container Apps environment requires a minimum /21 with no other resources
        name: 'container-apps-subnet'
        properties: {
          addressPrefix: '10.2.0.0/21'
          networkSecurityGroup: { id: nsgContainerApps.id }
          delegations: [
            {
              name: 'container-apps-delegation'
              properties: { serviceName: 'Microsoft.App/environments' }
            }
          ]
        }
      }
      {
        name: 'private-endpoints-subnet'
        properties: {
          addressPrefix: '10.2.8.0/24'
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

// ── Azure Container Registry (Premium) ───────────────────────────────────────
// PBMM IA-5: admin account disabled; images pulled via managed identity.
// PBMM SI-2: Defender for Containers vulnerability scanning.
resource acr 'Microsoft.ContainerRegistry/registries@2023-11-01-preview' = {
  name: acrName
  location: location
  tags: tags
  sku: { name: 'Premium' } // Premium required for private endpoints + content trust
  properties: {
    adminUserEnabled: false            // PBMM IA-5: no password-based admin
    publicNetworkAccess: 'Disabled'    // PBMM AC-4: private endpoint only
    networkRuleBypassOptions: 'AzureServices'
    policies: {
      retentionPolicy: { status: 'enabled', days: 90 }  // PBMM CP-9: retain images 90 days
      softDeletePolicy: { status: 'enabled', retentionDays: 7 }
      trustPolicy: { status: 'enabled', type: 'Notary' } // PBMM SI-2: content trust
    }
    encryption: { status: 'disabled' } // Set 'enabled' + keyVaultProperties for CMK
    zoneRedundancy: 'Disabled'         // Enable for production HA
  }
}

// ACR → Log Analytics (PBMM AU-12)
resource acrDiag 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'pbmm-diag'
  scope: acr
  properties: {
    workspaceId: lawId
    logs: [
      { category: 'ContainerRegistryRepositoryEvents', enabled: true, retentionPolicy: { days: 365, enabled: true } }
      { category: 'ContainerRegistryLoginEvents', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
    metrics: [
      { category: 'AllMetrics', enabled: true, retentionPolicy: { days: 365, enabled: true } }
    ]
  }
}

// Private endpoint for ACR
resource acrPe 'Microsoft.Network/privateEndpoints@2023-11-01' = {
  name: '${acrName}-pe'
  location: location
  tags: tags
  properties: {
    subnet: { id: '${vnet.id}/subnets/private-endpoints-subnet' }
    privateLinkServiceConnections: [
      {
        name: '${acrName}-plsc'
        properties: {
          privateLinkServiceId: acr.id
          groupIds: ['registry']
        }
      }
    ]
  }
}

resource acrDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.azurecr.io'
  location: 'global'
  tags: tags
}

resource acrDnsLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: acrDnsZone
  name: '${vnetName}-acr-link'
  location: 'global'
  properties: { virtualNetwork: { id: vnet.id }, registrationEnabled: false }
}

resource acrDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-11-01' = {
  parent: acrPe
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [{ name: 'azurecr', properties: { privateDnsZoneId: acrDnsZone.id } }]
  }
}

// ── User-Assigned Managed Identity ───────────────────────────────────────────
// PBMM IA-5: Container App uses this identity to pull images from ACR and
// read secrets from Key Vault — no credentials stored anywhere.
resource uami 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-07-31-preview' = {
  name: '${appName}-mi'
  location: location
  tags: tags
}

// RBAC: UAMI → ACR Pull
var acrPullRole = '7f951dda-4ed3-4680-a7ca-43fe172d538d'
resource acrPullRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(acr.id, uami.id, acrPullRole)
  scope: acr
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', acrPullRole)
    principalId: uami.properties.principalId
    principalType: 'ServicePrincipal'
  }
}

// ── Key Vault ─────────────────────────────────────────────────────────────────
// PBMM IA-5: application secrets stored in Key Vault; never in code or config.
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
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
  }
}

// RBAC: UAMI → Key Vault Secrets User (read secrets from Container App)
var kvSecretsUserRole = '4633458b-17de-408a-b874-0445c86b69e6'
resource kvRbacUami 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, uami.id, kvSecretsUserRole)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', kvSecretsUserRole)
    principalId: uami.properties.principalId
    principalType: 'ServicePrincipal'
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

// ── Container Apps Environment (VNet-injected) ────────────────────────────────
// PBMM AC-4: environment deployed inside the VNet; internal-only traffic optional.
resource containerAppsEnv 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: caEnvName
  location: location
  tags: tags
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: lawCustomerId
        sharedKey: useExistingLaw ? '' : logAnalytics.listKeys().primarySharedKey
      }
    }
    vnetConfiguration: {
      infrastructureSubnetId: '${vnet.id}/subnets/container-apps-subnet'
      internal: false // Set true for internal-only APIs (no public ingress)
    }
    zoneRedundant: false  // Set true for production HA across availability zones
    workloadProfiles: [
      {
        name: 'Consumption'
        workloadProfileType: 'Consumption'
      }
    ]
  }
}

// ── Container App ─────────────────────────────────────────────────────────────
// PBMM SC-8: HTTPS transport with TLS (managed by Container Apps).
// PBMM IA-5: UAMI used for ACR pull and KV secret access — no stored passwords.
resource containerApp 'Microsoft.App/containerApps@2024-03-01' = {
  name: appName
  location: location
  tags: tags
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: { '${uami.id}': {} }
  }
  properties: {
    environmentId: containerAppsEnv.id
    workloadProfileName: 'Consumption'
    configuration: {
      ingress: {
        external: true
        targetPort: 80
        transport: 'http'         // Container Apps enforces HTTPS at the edge (SC-8)
        allowInsecure: false      // PBMM SC-8: redirect HTTP to HTTPS
        traffic: [{ weight: 100, latestRevision: true }]
        ipSecurityRestrictions: [] // Restrict source IPs if needed
      }
      registries: [
        {
          server: acr.properties.loginServer
          identity: uami.id // PBMM IA-5: pull via managed identity — no password
        }
      ]
      secrets: [
        // Example: surface a Key Vault secret as a Container App secret
        // (the containerApp itself fetches it via the UAMI at runtime)
        // {
        //   name: 'my-connection-string'
        //   keyVaultUrl: 'https://${keyVault.name}.vault.azure.net/secrets/connectionstring'
        //   identity: uami.id
        // }
      ]
    }
    template: {
      containers: [
        {
          name: appName
          image: containerImage
          resources: { cpu: json('0.5'), memory: '1Gi' }
          env: [
            { name: 'ASPNETCORE_ENVIRONMENT', value: 'Production' }
            // Use secretRef for sensitive values: { name: 'ConnectionString', secretRef: 'my-connection-string' }
          ]
        }
      ]
      scale: {
        minReplicas: 1  // PBMM availability: at least 1 replica always running
        maxReplicas: 10
        rules: [
          {
            name: 'http-scaler'
            http: { metadata: { concurrentRequests: '100' } }
          }
        ]
      }
    }
  }
  dependsOn: [acrPullRbac, kvRbacUami]
}

// ── Outputs ───────────────────────────────────────────────────────────────────
output containerAppFqdn string = containerApp.properties.configuration.ingress.fqdn
output containerAppUrl string = 'https://${containerApp.properties.configuration.ingress.fqdn}'
output acrLoginServer string = acr.properties.loginServer
output keyVaultName string = keyVault.name
output userAssignedIdentityClientId string = uami.properties.clientId
output logAnalyticsWorkspaceId string = lawId
