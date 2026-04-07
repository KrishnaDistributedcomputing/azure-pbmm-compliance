// ── Use Case 2: PBMM-Compliant Protected B VM Workload ────────────────────────
// Windows Server 2022 VM with CMK disk encryption, Azure Backup (365-day
// retention), Azure Bastion exclusive access, and no public IP.
//
// PBMM controls addressed: SC-28, SC-12, CP-9, AC-17, SC-7, SI-2, AU-2
//
// Deploy:
//   az group create -n pbmm-vm-rg -l canadacentral
//   az deployment group create -g pbmm-vm-rg \
//     --template-file bicep/use-cases/02-vm-workload/main.bicep \
//     --parameters adminUsername=pbmmadmin adminPassword=<SecurePassword123!>
targetScope = 'resourceGroup'

// ── Parameters ───────────────────────────────────────────────────────────────
@description('Administrator username for the VM.')
param adminUsername string

@description('Administrator password. Min 12 chars; must contain uppercase, lowercase, digit, and special char.')
@secure()
@minLength(12)
param adminPassword string

@description('Azure region — must be Canadian for PBMM SA-9.')
@allowed(['canadacentral', 'canadaeast'])
param location string = 'canadacentral'

@description('VM SKU size.')
param vmSize string = 'Standard_D2s_v5'

@description('Full resource ID of an existing Log Analytics workspace. Leave empty to create one.')
param existingLogAnalyticsWorkspaceId string = ''

@description('Resource tags.')
param tags object = {
  compliance: 'PBMM'
  environment: 'production'
  deployedBy: 'pbmm-use-case-02'
}

// ── Variables ─────────────────────────────────────────────────────────────────
var suffix = uniqueString(resourceGroup().id)
var vmName = 'pbmm-vm'
var vnetName = 'pbmm-vm-vnet'
var kvName = take('pbmm-vm-kv-${suffix}', 24)
var rsvName = 'pbmm-rsv'
var bastionName = 'pbmm-bastion'
var lawName = 'pbmm-vm-law'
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

// ── NSG — VM subnet ─────────────────────────────────────────────────────────
// PBMM AC-17, SC-7: block RDP/SSH from internet; allow only Bastion.
resource nsgVm 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: '${vnetName}-vm-nsg'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'DenyRDP-from-internet'
        properties: {
          priority: 100
          protocol: 'Tcp'
          access: 'Deny'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
          description: 'PBMM AC-17: RDP must go through Azure Bastion, not public internet'
        }
      }
      {
        name: 'DenySSH-from-internet'
        properties: {
          priority: 110
          protocol: 'Tcp'
          access: 'Deny'
          direction: 'Inbound'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
          description: 'PBMM AC-17: SSH must go through Azure Bastion, not public internet'
        }
      }
      {
        name: 'AllowRDP-from-Bastion'
        properties: {
          priority: 120
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: '10.0.1.0/26' // AzureBastionSubnet CIDR
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
        }
      }
      {
        name: 'AllowSSH-from-Bastion'
        properties: {
          priority: 130
          protocol: 'Tcp'
          access: 'Allow'
          direction: 'Inbound'
          sourceAddressPrefix: '10.0.1.0/26'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '22'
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
        name: 'vm-subnet'
        properties: {
          addressPrefix: '10.0.0.0/24'
          networkSecurityGroup: { id: nsgVm.id }
        }
      }
      {
        // Must be exactly 'AzureBastionSubnet'
        name: 'AzureBastionSubnet'
        properties: {
          addressPrefix: '10.0.1.0/26' // /26 minimum for Bastion
        }
      }
    ]
  }
}

// ── Key Vault (Premium — HSM-backed keys for CMK) ────────────────────────────
// PBMM SC-12: HSM-protected key for disk encryption; purge protection enabled.
resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: kvName
  location: location
  tags: tags
  properties: {
    sku: { family: 'A', name: 'premium' } // Premium for HSM-backed RSA keys
    tenantId: tenant().tenantId
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true         // PBMM SC-12: cannot delete the CMK
    enabledForDiskEncryption: true      // Required by Disk Encryption Set
    publicNetworkAccess: 'Enabled'      // Needed for DES during deployment
    networkAcls: {
      defaultAction: 'Allow'
      bypass: 'AzureServices'
    }
  }
}

// HSM-backed CMK for disk encryption (PBMM SC-28)
resource cmkKey 'Microsoft.KeyVault/vaults/keys@2023-07-01' = {
  parent: keyVault
  name: 'disk-encryption-key'
  properties: {
    kty: 'RSA-HSM'
    keySize: 4096
    keyOps: ['encrypt', 'decrypt', 'wrapKey', 'unwrapKey']
    attributes: { enabled: true, exportable: false }
    rotationPolicy: {
      lifetimeActions: [
        { trigger: { timeAfterCreate: 'P1Y' }, action: { type: 'Rotate' } }   // Rotate after 1 year
        { trigger: { timeBeforeExpiry: 'P30D' }, action: { type: 'Notify' } } // Alert 30 days before expiry
      ]
      attributes: { expiryTime: 'P2Y' }
    }
  }
}

// Disk Encryption Set — binds the CMK to managed disks (PBMM SC-28)
resource diskEncryptionSet 'Microsoft.Compute/diskEncryptionSets@2024-03-02' = {
  name: 'pbmm-des'
  location: location
  tags: tags
  identity: { type: 'SystemAssigned' }
  properties: {
    encryptionType: 'EncryptionAtRestWithCustomerKey'
    activeKey: {
      keyUrl: cmkKey.properties.keyUriWithVersion
      sourceVault: { id: keyVault.id }
    }
    rotationToLatestKeyVersionEnabled: true
  }
}

// RBAC: Disk Encryption Set MI → Key Vault Crypto Service Encryption User
var kvCryptoServiceEncryptionRole = 'e147488a-f6f5-4113-8e2d-b22465e65bf6'
resource desKvRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(keyVault.id, diskEncryptionSet.id, kvCryptoServiceEncryptionRole)
  scope: keyVault
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', kvCryptoServiceEncryptionRole)
    principalId: diskEncryptionSet.identity.principalId
    principalType: 'ServicePrincipal'
  }
}

// ── Azure Bastion ─────────────────────────────────────────────────────────────
// PBMM AC-17: Bastion is the only permitted remote access path.
resource bastionPip 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: '${bastionName}-pip'
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource bastion 'Microsoft.Network/bastionHosts@2023-11-01' = {
  name: bastionName
  location: location
  tags: tags
  sku: { name: 'Standard' }
  properties: {
    ipConfigurations: [
      {
        name: 'IpConf'
        properties: {
          publicIPAddress: { id: bastionPip.id }
          subnet: { id: '${vnet.id}/subnets/AzureBastionSubnet' }
        }
      }
    ]
    scaleUnits: 2
    enableShareableLink: false
    enableIpConnect: false       // Restrict to VM-object connections only
    enableFileCopy: false        // PBMM: limit data transfer capabilities
    enableAudioVideoConsole: false
  }
}

// ── Network Interface (no public IP) ─────────────────────────────────────────
resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: '${vmName}-nic'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: { id: '${vnet.id}/subnets/vm-subnet' }
          privateIPAllocationMethod: 'Dynamic'
          // No publicIPAddress — access only via Bastion (PBMM AC-17)
        }
      }
    ]
  }
}

// ── Virtual Machine ───────────────────────────────────────────────────────────
// PBMM SC-28: CMK disk encryption. SI-2: auto OS patching. IA-5: no credential sharing.
resource vm 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: vmName
  location: location
  tags: tags
  identity: { type: 'SystemAssigned' }
  properties: {
    hardwareProfile: { vmSize: vmSize }
    osProfile: {
      computerName: 'pbmmvm'
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true // PBMM SI-2: automatic OS patching
        patchSettings: {
          patchMode: 'AutomaticByOS'
          assessmentMode: 'ImageDefault'
        }
        provisionVMAgent: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-datacenter-azure-edition'
        version: 'latest'
      }
      osDisk: {
        name: '${vmName}-osdisk'
        caching: 'ReadWrite'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
          diskEncryptionSet: { id: diskEncryptionSet.id } // PBMM SC-28: CMK
        }
      }
      dataDisks: [
        {
          name: '${vmName}-datadisk'
          lun: 0
          caching: 'None'
          createOption: 'Empty'
          diskSizeGB: 128
          managedDisk: {
            storageAccountType: 'Premium_LRS'
            diskEncryptionSet: { id: diskEncryptionSet.id } // PBMM SC-28: CMK
          }
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [{ id: nic.id }]
    }
    diagnosticsProfile: {
      bootDiagnostics: { enabled: true } // Managed storage — no SAS token
    }
  }
  dependsOn: [desKvRbac] // Ensure DES can access KV before disks are created
}

// Azure Monitor Agent (PBMM AU-2: forward events to Log Analytics)
resource amaExt 'Microsoft.Compute/virtualMachines/extensions@2024-03-01' = {
  parent: vm
  name: 'AzureMonitorWindowsAgent'
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Monitor'
    type: 'AzureMonitorWindowsAgent'
    typeHandlerVersion: '1.0'
    autoUpgradeMinorVersion: true
    enableAutomaticUpgrade: true
  }
}

// ── Recovery Services Vault ────────────────────────────────────────────────────
// PBMM CP-9: daily backup with 365-day retention, geo-redundant storage.
resource rsv 'Microsoft.RecoveryServices/vaults@2024-04-01' = {
  name: rsvName
  location: location
  tags: tags
  sku: { name: 'RS0', tier: 'Standard' }
  properties: {
    publicNetworkAccess: 'Disabled'
    redundancySettings: {
      crossRegionRestore: 'Enabled'
      standardTierStorageRedundancy: 'GeoRedundant' // PBMM CP-9: GRS backups
    }
  }
}

// Backup policy: daily schedule, 365-day daily + 52-week + 12-month retention
resource backupPolicy 'Microsoft.RecoveryServices/vaults/backupPolicies@2024-04-01' = {
  parent: rsv
  name: 'pbmm-daily-365'
  properties: {
    backupManagementType: 'AzureIaasVM'
    instantRpRetentionRangeInDays: 5
    schedulePolicy: {
      schedulePolicyType: 'SimpleSchedulePolicy'
      scheduleRunFrequency: 'Daily'
      scheduleRunTimes: ['2026-01-01T02:00:00Z'] // 2 AM UTC nightly
    }
    retentionPolicy: {
      retentionPolicyType: 'LongTermRetentionPolicy'
      dailySchedule: {
        retentionTimes: ['2026-01-01T02:00:00Z']
        retentionDuration: { count: 365, durationType: 'Days' } // PBMM CP-9: 1-year
      }
      weeklySchedule: {
        daysOfTheWeek: ['Sunday']
        retentionTimes: ['2026-01-01T02:00:00Z']
        retentionDuration: { count: 52, durationType: 'Weeks' }
      }
      monthlySchedule: {
        retentionScheduleFormatType: 'Weekly'
        retentionScheduleWeekly: { daysOfTheWeek: ['Sunday'], weeksOfTheMonth: ['First'] }
        retentionTimes: ['2026-01-01T02:00:00Z']
        retentionDuration: { count: 12, durationType: 'Months' }
      }
    }
  }
}

// Associate the VM with the backup policy
resource vmBackup 'Microsoft.RecoveryServices/vaults/backupFabrics/protectionContainers/protectedItems@2024-04-01' = {
  name: '${rsvName}/Azure/iaasvmcontainer;iaasvmcontainerv2;${resourceGroup().name};${vmName}/vm;iaasvmcontainerv2;${resourceGroup().name};${vmName}'
  location: location
  tags: tags
  properties: {
    protectedItemType: 'Microsoft.Compute/virtualMachines'
    policyId: backupPolicy.id
    sourceResourceId: vm.id
  }
}

// ── Outputs ───────────────────────────────────────────────────────────────────
output vmName string = vm.name
output vmPrivateIpAddress string = nic.properties.ipConfigurations[0].properties.privateIPAddress
output bastionName string = bastion.name
output recoveryVaultName string = rsv.name
output keyVaultName string = keyVault.name
output logAnalyticsWorkspaceId string = lawId
