// ── Resource-group scoped entry point for PBMM prerequisite infrastructure ───
// Referenced by the GitHub Actions deploy workflow (azure/arm-deploy action).
//
// Deploy manually:
//   az group create -n pbmm-monitoring-rg -l canadacentral
//   az deployment group create \
//     --resource-group pbmm-monitoring-rg \
//     --template-file bicep/main.bicep \
//     --parameters @bicep/main.bicepparam
targetScope = 'resourceGroup'

@description('Name of the Log Analytics workspace to create.')
param workspaceName string = 'pbmm-law'

@description('Azure region. Must be a Canadian region for PBMM SA-9 compliance.')
@allowed([
  'canadacentral'
  'canadaeast'
])
param location string = 'canadacentral'

@description('Log retention period in days. PBMM minimum is 365.')
@minValue(365)
@maxValue(730)
param retentionInDays int = 365

@description('Additional resource tags.')
param tags object = {
  compliance: 'PBMM'
  environment: 'production'
  managedBy: 'pbmm-deployment-pipeline'
}

// ── Log Analytics + Sentinel ─────────────────────────────────────────────────
module logAnalytics 'modules/log-analytics.bicep' = {
  name: 'deploy-log-analytics'
  params: {
    workspaceName: workspaceName
    location: location
    retentionInDays: retentionInDays
    tags: tags
  }
}

// ── Outputs consumed by the deploy pipeline ──────────────────────────────────
@description('Full resource ID of the Log Analytics workspace (passed to Deploy-PBMMPolicies.ps1).')
output logAnalyticsWorkspaceId string = logAnalytics.outputs.logAnalyticsWorkspaceId

@description('Workspace name.')
output logAnalyticsWorkspaceName string = logAnalytics.outputs.workspaceName
