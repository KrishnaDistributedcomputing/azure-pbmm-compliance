// ── Tenant-level deployment: Management Group hierarchy for PBMM ─────────────
// Deploy with:  az deployment tenant create --location canadacentral --template-file bicep/modules/management-groups.bicep
targetScope = 'tenant'

@description('Display name prefix for management groups.')
param orgPrefix string = 'PBMM'

@description('Tenant root management group ID (same as your Entra tenant ID).')
param tenantRootId string

// ── Production MG ────────────────────────────────────────────────────────────
resource mgProduction 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Production'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Production'
    details: {
      parent: {
        id: tenantResourceId('Microsoft.Management/managementGroups', tenantRootId)
      }
    }
  }
}

resource mgProdWorkloads 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Prod-Workloads'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Production Workloads'
    details: {
      parent: {
        id: mgProduction.id
      }
    }
  }
}

resource mgProdShared 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Prod-Shared'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Production Shared Services'
    details: {
      parent: {
        id: mgProduction.id
      }
    }
  }
}

// ── Non-Production MG ────────────────────────────────────────────────────────
resource mgNonProd 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-NonProduction'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Non-Production'
    details: {
      parent: {
        id: tenantResourceId('Microsoft.Management/managementGroups', tenantRootId)
      }
    }
  }
}

resource mgDev 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Development'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Development'
    details: {
      parent: {
        id: mgNonProd.id
      }
    }
  }
}

resource mgTest 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Testing'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Testing'
    details: {
      parent: {
        id: mgNonProd.id
      }
    }
  }
}

// ── Sandbox MG ───────────────────────────────────────────────────────────────
resource mgSandbox 'Microsoft.Management/managementGroups@2023-04-01' = {
  name: '${orgPrefix}-Sandbox'
  scope: tenant()
  properties: {
    displayName: '${orgPrefix} Sandbox'
    details: {
      parent: {
        id: tenantResourceId('Microsoft.Management/managementGroups', tenantRootId)
      }
    }
  }
}

// ── Outputs ──────────────────────────────────────────────────────────────────
output productionMgId string = mgProduction.id
output nonProductionMgId string = mgNonProd.id
output sandboxMgId string = mgSandbox.id
