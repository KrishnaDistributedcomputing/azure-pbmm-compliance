@description('Name of the Log Analytics workspace')
param workspaceName string

@description('Azure region for the workspace. Must be a Canadian region for PBMM compliance.')
@allowed([
  'canadacentral'
  'canadaeast'
])
param location string = 'canadacentral'

@description('Retention period in days. PBMM requires a minimum of 365 days.')
@minValue(365)
@maxValue(730)
param retentionInDays int = 365

@description('Workspace SKU.')
@allowed([
  'PerGB2018'
  'CapacityReservation'
])
param sku string = 'PerGB2018'

@description('Tags to apply to all resources.')
param tags object = {}

// ── Log Analytics Workspace ──────────────────────────────────────────────────
resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: workspaceName
  location: location
  tags: union(tags, {
    purpose: 'pbmm-monitoring'
    compliance: 'PBMM'
  })
  properties: {
    sku: {
      name: sku
    }
    retentionInDays: retentionInDays
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
      disableLocalAuth: true            // Force AAD authentication only (PBMM IA-2)
    }
    workspaceCapping: {
      dailyQuotaGb: -1                  // No cap; set per-environment if needed
    }
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

// ── Microsoft Sentinel (optional – comment out if not required) ─────────────
// Sentinel adds UEBA and analytics; recommended for PBMM workloads
resource sentinel 'Microsoft.SecurityInsights/onboardingStates@2023-09-01-preview' = {
  scope: workspace
  name: 'default'
  properties: {}
}

// ── Activity Log solution ────────────────────────────────────────────────────
resource activityLogSolution 'Microsoft.OperationsManagement/solutions@2015-11-01-preview' = {
  name: 'AzureActivity(${workspaceName})'
  location: location
  tags: tags
  plan: {
    name: 'AzureActivity(${workspaceName})'
    publisher: 'Microsoft'
    product: 'OMSGallery/AzureActivity'
    promotionCode: ''
  }
  properties: {
    workspaceResourceId: workspace.id
  }
}

// ── Security Center solution ─────────────────────────────────────────────────
resource securitySolution 'Microsoft.OperationsManagement/solutions@2015-11-01-preview' = {
  name: 'Security(${workspaceName})'
  location: location
  tags: tags
  plan: {
    name: 'Security(${workspaceName})'
    publisher: 'Microsoft'
    product: 'OMSGallery/Security'
    promotionCode: ''
  }
  properties: {
    workspaceResourceId: workspace.id
  }
}

// ── Outputs ──────────────────────────────────────────────────────────────────
@description('Full resource ID of the Log Analytics workspace.')
output workspaceId string = workspace.id

@description('Log Analytics workspace resource ID (alias for policy parameter).')
output logAnalyticsWorkspaceId string = workspace.id

@description('Workspace name.')
output workspaceName string = workspace.name

@description('Workspace customer ID (GUID used in some API calls).')
output workspaceCustomerId string = workspace.properties.customerId
