using 'main.bicep'

// ── Update these values before deploying ─────────────────────────────────────

param workspaceName = 'pbmm-law'

// Must be canadacentral or canadaeast (PBMM SA-9 data residency)
param location = 'canadacentral'

// PBMM minimum retention is 365 days
param retentionInDays = 365

param tags = {
  compliance: 'PBMM'
  environment: 'production'
  deployedBy: 'pbmm-deployment-pipeline'
  costCentre: 'YOUR_COST_CENTRE'
}
