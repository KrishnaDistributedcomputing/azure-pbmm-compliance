# Brownfield PBMM Deployment Guide

## Overview

This guide provides a complete step-by-step process for implementing Canada Federal PBMM compliance in an **existing** Azure environment with live resources and active workloads.

**Timeline**: 12-20 weeks for technical implementation
**Risk Level**: Higher than greenfield (production impact possible)
**Team Size**: 5-8 people (includes additional testing and migration resources)

---

## Table of Contents

1. [Pre-Assessment & Discovery (Week 1-3)](#phase-1-pre-assessment--discovery)
2. [Gap Analysis & Planning (Week 3-5)](#phase-2-gap-analysis--planning)
3. [Remediation Strategy (Week 5-7)](#phase-3-remediation-strategy)
4. [Pilot Implementation (Week 7-9)](#phase-4-pilot-implementation)
5. [Phased Rollout (Week 9-15)](#phase-5-phased-rollout)
6. [Migration & Remediation (Week 15-18)](#phase-6-migration--remediation)
7. [Validation & Optimization (Week 18-20)](#phase-7-validation--optimization)
8. [Continuous Compliance (Ongoing)](#phase-8-continuous-compliance)

---

## Critical Brownfield Considerations

### Key Challenges

| Challenge | Impact | Mitigation |
|-----------|--------|------------|
| **Existing workloads** | Cannot take offline | Phased approach, maintenance windows |
| **Non-compliant resources** | Must remediate or migrate | Exemption process, parallel environments |
| **Unknown dependencies** | Discovery gaps | Comprehensive inventory, dependency mapping |
| **User disruption** | Business continuity risk | Communication plan, rollback procedures |
| **Technical debt** | Complexity in remediation | Prioritization matrix, iterative approach |
| **Data residency violations** | Critical compliance gap | Immediate migration plan |

### Risk Management Framework

```
Risk Level = (Likelihood × Impact × Detectability) / Control Effectiveness

Prioritization:
1. Critical (Score 8-10): Immediate action required
2. High (Score 6-7): Address within 30 days
3. Medium (Score 4-5): Address within 90 days
4. Low (Score 1-3): Address within 180 days
```

---

## Phase 1: Pre-Assessment & Discovery (Week 1-3)

### Step 1.1: Inventory All Azure Resources

#### Automated Inventory Script

```powershell
# Comprehensive resource inventory
$inventory = @()

# Get all subscriptions
$subscriptions = Get-AzSubscription

foreach ($sub in $subscriptions) {
    Set-AzContext -SubscriptionId $sub.Id
    
    # Get all resources
    $resources = Get-AzResource -ExpandProperties
    
    foreach ($resource in $resources) {
        $inventory += [PSCustomObject]@{
            SubscriptionName = $sub.Name
            SubscriptionId = $sub.Id
            ResourceGroup = $resource.ResourceGroupName
            ResourceName = $resource.Name
            ResourceType = $resource.ResourceType
            Location = $resource.Location
            Tags = ($resource.Tags | ConvertTo-Json -Compress)
            CreatedTime = $resource.Properties.createdTime
            ChangedTime = $resource.Properties.changedTime
        }
    }
}

# Export to CSV
$inventory | Export-Csv -Path "azure-inventory-$(Get-Date -Format 'yyyy-MM-dd').csv" -NoTypeInformation

# Generate summary statistics
$inventory | Group-Object ResourceType | Sort-Object Count -Descending | 
    Select-Object Name, Count | 
    Export-Csv -Path "azure-inventory-summary.csv" -NoTypeInformation
```

#### Compliance Assessment Script

```powershell
# Check for PBMM violations
$violations = @()

# 1. Check data residency (resources outside Canada)
$nonCanadianResources = $inventory | Where-Object {
    $_.Location -notin @('canadacentral', 'canadaeast', 'global') -and
    $_.ResourceType -ne 'microsoft.aad/domainservices'
}

foreach ($resource in $nonCanadianResources) {
    $violations += [PSCustomObject]@{
        Type = "DataResidency"
        Severity = "Critical"
        Resource = $resource.ResourceName
        Issue = "Resource located in $($resource.Location)"
        Remediation = "Migrate to Canada Central or Canada East"
    }
}

# 2. Check storage account encryption
$storageAccounts = Get-AzStorageAccount

foreach ($sa in $storageAccounts) {
    if ($sa.MinimumTlsVersion -ne 'TLS1_2') {
        $violations += [PSCustomObject]@{
            Type = "EncryptionInTransit"
            Severity = "Critical"
            Resource = $sa.StorageAccountName
            Issue = "TLS version is $($sa.MinimumTlsVersion)"
            Remediation = "Update to TLS 1.2 minimum"
        }
    }
}

# 3. Check for public access on storage
foreach ($sa in $storageAccounts) {
    if ($sa.AllowBlobPublicAccess -eq $true) {
        $violations += [PSCustomObject]@{
            Type = "PublicAccess"
            Severity = "High"
            Resource = $sa.StorageAccountName
            Issue = "Public blob access enabled"
            Remediation = "Disable public access"
        }
    }
}

# 4. Check NSG assignments on subnets
$vnets = Get-AzVirtualNetwork

foreach ($vnet in $vnets) {
    foreach ($subnet in $vnet.Subnets) {
        if ($subnet.Name -notin @('GatewaySubnet','AzureFirewallSubnet','AzureBastionSubnet') -and 
            $null -eq $subnet.NetworkSecurityGroup) {
            $violations += [PSCustomObject]@{
                Type = "NetworkSegmentation"
                Severity = "High"
                Resource = "$($vnet.Name)/$($subnet.Name)"
                Issue = "No NSG attached to subnet"
                Remediation = "Create and attach NSG"
            }
        }
    }
}

# 5. Check VM disk encryption
$vms = Get-AzVM

foreach ($vm in $vms) {
    $diskEncryption = Get-AzVMDiskEncryptionStatus -ResourceGroupName $vm.ResourceGroupName -VMName $vm.Name
    
    if ($diskEncryption.OsVolumeEncrypted -ne 'Encrypted') {
        $violations += [PSCustomObject]@{
            Type = "DiskEncryption"
            Severity = "Critical"
            Resource = $vm.Name
            Issue = "OS disk not encrypted"
            Remediation = "Enable Azure Disk Encryption"
        }
    }
}

# 6. Check for unprotected VMs (no backup)
$backupVMs = @()
$vaults = Get-AzRecoveryServicesVault

foreach ($vault in $vaults) {
    Set-AzRecoveryServicesVaultContext -Vault $vault
    $backupItems = Get-AzRecoveryServicesBackupItem -BackupManagementType AzureVM -WorkloadType AzureVM
    $backupVMs += $backupItems.VirtualMachineId
}

foreach ($vm in $vms) {
    if ($vm.Id -notin $backupVMs) {
        $violations += [PSCustomObject]@{
            Type = "BackupProtection"
            Severity = "Medium"
            Resource = $vm.Name
            Issue = "VM not protected with Azure Backup"
            Remediation = "Configure backup policy"
        }
    }
}

# Export violations
$violations | Export-Csv -Path "pbmm-violations-$(Get-Date -Format 'yyyy-MM-dd').csv" -NoTypeInformation

# Generate summary by severity
$violations | Group-Object Severity | 
    Select-Object Name, Count |
    Sort-Object @{Expression={
        switch($_.Name) {
            'Critical' {1}
            'High' {2}
            'Medium' {3}
            'Low' {4}
        }
    }} | Format-Table
```

### Step 1.2: Document Application Dependencies

#### Dependency Mapping Template

```markdown
## Application: [Application Name]

### Technical Architecture
- Frontend: [Technology stack, IPs, FQDNs]
- Backend: [Services, databases, APIs]
- Storage: [Storage accounts, file shares]
- External Dependencies: [Third-party services, on-prem connections]

### Network Requirements
- Inbound: [Required inbound connections]
- Outbound: [Required outbound connections]  
- Ports: [TCP/UDP ports used]

### Data Classification
- Maximum classification: [Protected B / Protected A / Unclassified]
- Data types: [PII, financial, operational]
- Regulatory requirements: [Privacy Act, etc.]

### Business Impact
- Business criticality: [Critical / High / Medium / Low]
- RPO: [Recovery Point Objective in hours]
- RTO: [Recovery Time Objective in hours]
- Maintenance window: [Acceptable downtime window]

### Current Compliance Status
- Data residency: [✓ Compliant / ✗ Non-compliant]
- Encryption: [✓ Compliant / ✗ Non-compliant]
- Network security: [✓ Compliant / ✗ Non-compliant]
- Backup: [✓ Compliant / ✗ Non-compliant]
```

### Step 1.3: Identify Compliance Gaps

#### Gap Analysis Report Structure

```
1. EXECUTIVE SUMMARY
   - Overall compliance score: X%
   - Critical gaps: X items
   - Estimated remediation effort: X weeks
   - Estimated cost: $X

2. DATA RESIDENCY GAPS
   - Resources outside Canada: X
   - Migration complexity: [Simple / Moderate / Complex]
   - Business impact: [Low / Medium / High]

3. ENCRYPTION GAPS
   - Unencrypted storage: X accounts
   - VMs without disk encryption: X
   - TLS version issues: X resources

4. NETWORK SECURITY GAPS
   - Subnets without NSGs: X
   - Public endpoints: X
   - Missing firewall rules: X

5. IDENTITY & ACCESS GAPS
   - Accounts without MFA: X
   - Excessive permissions: X
   - Inactive accounts: X

6. LOGGING & MONITORING GAPS
   - Resources without diagnostics: X
   - Log retention < 365 days: X
   - Missing security alerts: X

7. BACKUP & RECOVERY GAPS
   - VMs without backup: X
   - Untested recovery plans: X
   - Missing disaster recovery: X
```

---

## Phase 2: Gap Analysis & Planning (Week 3-5)

### Step 2.1: Prioritize Remediation

#### Prioritization Matrix

```
Priority = (Compliance Impact × Business Impact × Risk Level) / Remediation Effort

Compliance Impact (1-5):
5 = Blocking issue (prevents ATO)
4 = Major gap (multiple controls affected)
3 = Moderate gap (single control affected)
2 = Minor gap (control partially implemented)
1 = Enhancement (improves security posture)

Business Impact (1-5):
5 = Mission critical (cannot take offline)
4 = High impact (limited maintenance windows)
3 = Moderate impact (flexible scheduling)
2 = Low impact (can schedule anytime)
1 = No impact (dev/test only)

Risk Level (1-5):
5 = Active exploitation possible
4 = High likelihood of breach
3 = Moderate risk
2 = Low risk
1 = Minimal risk

Remediation Effort (1-5):
1 = < 1 day (simple configuration change)
2 = 1-3 days (requires testing)
3 = 1-2 weeks (migration required)
4 = 2-4 weeks (complex migration)
5 = > 1 month (architectural change)
```

#### Example Prioritization

```powershell
# Calculate priorities
$gaps = Import-Csv "pbmm-violations.csv"

$prioritized = $gaps | ForEach-Object {
    $complianceImpact = switch ($_.Type) {
        'DataResidency' {5}
        'DiskEncryption' {5}
        'EncryptionInTransit' {4}
        'PublicAccess' {4}
        'NetworkSegmentation' {3}
        'BackupProtection' {3}
        default {2}
    }
    
    # This would come from business impact assessment
    $businessImpact = 3  # Placeholder
    
    $riskLevel = switch ($_.Severity) {
        'Critical' {5}
        'High' {4}
        'Medium' {3}
        'Low' {2}
    }
    
    $remediationEffort = 2  # Placeholder - requires technical assessment
    
    $priority = ($complianceImpact * $businessImpact * $riskLevel) / $remediationEffort
    
    $_ | Add-Member -NotePropertyName 'Priority' -NotePropertyValue $priority -PassThru
}

$prioritized | Sort-Object Priority -Descending | 
    Export-Csv -Path "prioritized-gaps.csv" -NoTypeInformation
```

### Step 2.2: Create Remediation Roadmap

#### Phased Approach

**Phase 1: Quick Wins (Week 1-3)**
- Configuration-only changes
- No migration required
- Minimal business impact

Examples:
- Enable TLS 1.2 on storage accounts
- Configure diagnostic settings
- Create NSGs (in audit mode initially)
- Enable MFA for admin accounts

**Phase 2: Moderate Complexity (Week 4-8)**
- Some migration required
- Requires testing
- Scheduled maintenance windows

Examples:
- Attach NSGs to subnets (enforce mode)
- Enable disk encryption on VMs
- Configure Azure Backup
- Deploy Azure Firewall

**Phase 3: High Complexity (Week 9-16)**
- Data migration required
- Architectural changes
- Extended testing period

Examples:
- Migrate resources to Canadian regions
- Implement hub-spoke topology
- Deploy private endpoints
- Migrate to managed identities

**Phase 4: Optimization (Week 17+)**
- Security enhancements
- Automation
- Continuous improvement

### Step 2.3: Define Success Criteria

```markdown
## Go/No-Go Criteria

### Technical Criteria
- [ ] 95%+ policy compliance score
- [ ] All critical violations remediated
- [ ] All resources in Canadian regions
- [ ] Encryption enabled for all data at rest
- [ ] TLS 1.2+ for all data in transit
- [ ] NSGs on all production subnets
- [ ] 365-day log retention configured
- [ ] Backup configured for all production VMs
- [ ] Disaster recovery tested

### Business Criteria
- [ ] < 1% user impact during migration
- [ ] Zero data loss during migration
- [ ] Application performance maintained
- [ ] Rollback plan tested and ready
- [ ] Stakeholder approval obtained

### Compliance Criteria
- [ ] Documentation package complete
- [ ] Security assessment scheduled
- [ ] Remediation plan approved
- [ ] Exemptions documented and approved
```

---

## Phase 3: Remediation Strategy (Week 5-7)

### Step 3.1: Quick Wins - Configuration Changes

#### Enable TLS 1.2 on Storage Accounts

```powershell
# Get all storage accounts
$storageAccounts = Get-AzStorageAccount

# Update in batches to avoid throttling
$batchSize = 10
for ($i = 0; $i -lt $storageAccounts.Count; $i += $batchSize) {
    $batch = $storageAccounts[$i..([Math]::Min($i + $batchSize - 1, $storageAccounts.Count - 1))]
    
    foreach ($sa in $batch) {
        Write-Host "Updating $($sa.StorageAccountName)..."
        
        try {
            Set-AzStorageAccount `
                -ResourceGroupName $sa.ResourceGroupName `
                -Name $sa.StorageAccountName `
                -MinimumTlsVersion TLS1_2 `
                -AllowBlobPublicAccess $false `
                -EnableHttpsTrafficOnly $true
            
            Write-Host "  ✓ Updated successfully" -ForegroundColor Green
        }
        catch {
            Write-Host "  ✗ Failed: $_" -ForegroundColor Red
        }
    }
    
    # Rate limiting delay
    Start-Sleep -Seconds 5
}
```

#### Configure Diagnostic Settings

```powershell
# Deploy diagnostic settings to all resources
$workspace = Get-AzOperationalInsightsWorkspace `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -Name "law-shared-prod-cc-01"

$resourceTypes = @(
    "Microsoft.Compute/virtualMachines",
    "Microsoft.Network/networkSecurityGroups",
    "Microsoft.Storage/storageAccounts",
    "Microsoft.Sql/servers/databases",
    "Microsoft.KeyVault/vaults"
)

foreach ($type in $resourceTypes) {
    $resources = Get-AzResource -ResourceType $type
    
    foreach ($resource in $resources) {
        Write-Host "Configuring diagnostics for $($resource.Name)..."
        
        try {
            # Get available log categories for this resource type
            $categories = (Get-AzDiagnosticSettingCategory -ResourceId $resource.ResourceId).Name
            
            $logs = $categories | ForEach-Object {
                New-AzDiagnosticSettingLogSettingsObject -Category $_ -Enabled $true
            }
            
            New-AzDiagnosticSetting `
                -Name "diag-to-law" `
                -ResourceId $resource.ResourceId `
                -WorkspaceId $workspace.ResourceId `
                -Log $logs `
                -ErrorAction Continue
            
            Write-Host "  ✓ Configured successfully" -ForegroundColor Green
        }
        catch {
            Write-Host "  ✗ Failed: $_" -ForegroundColor Red
        }
    }
}
```

### Step 3.2: Medium Complexity - VM Disk Encryption

#### Enable Azure Disk Encryption

```powershell
# Prerequisites: Key Vault with disk encryption enabled
$keyVault = Get-AzKeyVault -ResourceGroupName "rg-shared-security-prod-cc-01" -VaultName "kv-shared-prod-cc-01"

# Get VMs without encryption
$vms = Get-AzVM

foreach ($vm in $vms) {
    $diskEncryption = Get-AzVMDiskEncryptionStatus `
        -ResourceGroupName $vm.ResourceGroupName `
        -VMName $vm.Name
    
    if ($diskEncryption.OsVolumeEncrypted -ne 'Encrypted') {
        Write-Host "Encrypting VM: $($vm.Name)"
        Write-Host "  WARNING: This requires VM restart during maintenance window!"
        
        # Confirm maintenance window
        $response = Read-Host "Proceed with encryption? (yes/no)"
        
        if ($response -eq 'yes') {
            try {
                Set-AzVMDiskEncryptionExtension `
                    -ResourceGroupName $vm.ResourceGroupName `
                    -VMName $vm.Name `
                    -DiskEncryptionKeyVaultUrl $keyVault.VaultUri `
                    -DiskEncryptionKeyVaultId $keyVault.ResourceId `
                    -VolumeType "All" `
                    -Force
                
                Write-Host "  ✓ Encryption initiated" -ForegroundColor Green
            }
            catch {
                Write-Host "  ✗ Failed: $_" -ForegroundColor Red
            }
        }
    }
}
```

### Step 3.3: High Complexity - Region Migration

#### Data Residency Violation Remediation

**Option 1: In-Place Migration (Lower Risk)**

```powershell
# For resources that support region change
# Example: Storage Account (requires manual copy)

$sourceStorage = Get-AzStorageAccount -ResourceGroupName "rg-app1-prod-eus-01" -Name "stapp1prodeus01"
$targetRG = "rg-app1-prod-cc-01"

# Create new storage account in Canada
$targetStorage = New-AzStorageAccount `
    -ResourceGroupName $targetRG `
    -Name "stapp1prodcc01" `
    -Location "canadacentral" `
    -SkuName $sourceStorage.Sku.Name `
    -Kind $sourceStorage.Kind `
    -MinimumTlsVersion "TLS1_2" `
    -EnableHttpsTrafficOnly $true

# Use AzCopy to migrate data
# Download AzCopy: https://aka.ms/downloadazcopy

$sourceContext = (Get-AzStorageAccount -ResourceGroupName $sourceStorage.ResourceGroupName -Name $sourceStorage.StorageAccountName).Context
$targetContext = (Get-AzStorageAccount -ResourceGroupName $targetStorage.ResourceGroupName -Name $targetStorage.StorageAccountName).Context

# Generate SAS tokens for migration
$sourceSAS = New-AzStorageAccountSASToken `
    -Service Blob,File,Table,Queue `
    -ResourceType Service,Container,Object `
    -Permission "racwdlup" `
    -Context $sourceContext `
    -ExpiryTime (Get-Date).AddHours(24)

$targetSAS = New-AzStorageAccountSASToken `
    -Service Blob,File,Table,Queue `
    -ResourceType Service,Container,Object `
    -Permission "racwdlup" `
    -Context $targetContext `
    -ExpiryTime (Get-Date).AddHours(24)

Write-Host "Run AzCopy command:"
Write-Host "azcopy copy 'https://$($sourceStorage.StorageAccountName).blob.core.windows.net/*$sourceSAS' 'https://$($targetStorage.StorageAccountName).blob.core.windows.net/$targetSAS' --recursive"
```

**Option 2: Parallel Environment (Lower Impact)**

```markdown
1. Build new PBMM-compliant environment in Canadian region
2. Deploy applications in parallel
3. Cutover during maintenance window
4. Keep old environment for rollback (30 days)
5. Decommission after validation
```

---

## Phase 4: Pilot Implementation (Week 7-9)

### Step 4.1: Select Pilot Workload

**Ideal Pilot Characteristics:**
- ✓ Non-mission-critical (can tolerate issues)
- ✓ Representative of production workloads
- ✓ Good documentation
- ✓ Supportive application team
- ✓ Flexible maintenance windows

### Step 4.2: Deploy PBMM Policies in Audit Mode

```powershell
# Deploy policies in audit-only mode first
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "pilot-subscription-id" `
    -LogAnalyticsWorkspaceId $workspace.ResourceId `
    -AssignPolicies

# Override effect to Audit for pilot
$assignment = Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"
$parameters = @{
    effect = @{ value = "Audit" }
    logAnalyticsWorkspaceId = @{ value = $workspace.ResourceId }
    retentionDays = @{ value = 365 }
}

Set-AzPolicyAssignment `
    -Id $assignment.ResourceId `
    -PolicyParameterObject $parameters
```

### Step 4.3: Monitor and Iterate

```powershell
# Daily compliance monitoring during pilot
for ($day = 1; $day -le 14; $day++) {
    Write-Host "=== Day $day Compliance Report ===" -ForegroundColor Cyan
    
    $compliance = Get-AzPolicyState `
        -PolicyAssignmentName "pbmm-compliance-assignment" `
        -SubscriptionId "pilot-subscription-id"
    
    $summary = $compliance | Group-Object ComplianceState | 
        Select-Object Name, Count
    
    $summary | Format-Table
    
    # Export daily report
    $compliance | Export-Csv -Path "pilot-compliance-day$day.csv" -NoTypeInformation
    
    Start-Sleep -Seconds 86400  # Wait 24 hours
}
```

---

## Phase 5: Phased Rollout (Week 9-15)

### Step 5.1: Wave-Based Deployment

**Wave 1: Non-Production Environments (Week 9-10)**
- Development subscriptions
- Test environments
- Sandbox subscriptions

**Wave 2: Low-Risk Production (Week 11-12)**
- Internal applications
- Read-only systems
- Batch processing

**Wave 3: Medium-Risk Production (Week 13-14)**
- Business applications
- Customer portals (non-critical)

**Wave 4: High-Risk Production (Week 15)**
- Mission-critical applications
- External-facing services
- Compliance-sensitive systems

### Step 5.2: Wave Deployment Template

```powershell
# Wave deployment script
param(
    [Parameter(Mandatory=$true)]
    [string]$WaveName,
    
    [Parameter(Mandatory=$true)]
    [string[]]$SubscriptionIds,
    
    [Parameter(Mandatory=$false)]
    [switch]$EnforceMode
)

$effect = if ($EnforceMode) { "Deny" } else { "Audit" }

foreach ($subId in $SubscriptionIds) {
    Write-Host "Deploying to subscription: $subId" -ForegroundColor Cyan
    
    # Deploy policies
    .\Deploy-PBMMPolicies.ps1 `
        -TargetScope Subscription `
        -TargetId $subId `
        -LogAnalyticsWorkspaceId $workspace.ResourceId `
        -AssignPolicies
    
    # Set appropriate effect
    $assignment = Get-AzPolicyAssignment `
        -Name "pbmm-compliance-assignment" `
        -Scope "/subscriptions/$subId"
    
    $parameters = @{
        effect = @{ value = $effect }
        logAnalyticsWorkspaceId = @{ value = $workspace.ResourceId }
        retentionDays = @{ value = 365 }
    }
    
    Set-AzPolicyAssignment `
        -Id $assignment.ResourceId `
        -PolicyParameterObject $parameters
    
    # Generate compliance report
    Start-Sleep -Seconds 300  # Wait for policy to process
    
    $compliance = Get-AzPolicyState `
        -PolicyAssignmentName "pbmm-compliance-assignment" `
        -SubscriptionId $subId
    
    $compliance | Export-Csv -Path "wave-$WaveName-$subId-initial.csv" -NoTypeInformation
}
```

### Step 5.3: Rollback Procedures

```powershell
# Emergency rollback script
param(
    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId
)

Write-Host "EMERGENCY ROLLBACK INITIATED" -ForegroundColor Red

# Remove policy assignment
$assignment = Get-AzPolicyAssignment `
    -Name "pbmm-compliance-assignment" `
    -Scope "/subscriptions/$SubscriptionId"

if ($assignment) {
    Remove-AzPolicyAssignment -Id $assignment.ResourceId -Confirm:$false
    Write-Host "Policy assignment removed" -ForegroundColor Yellow
}

# Document rollback
$rollbackLog = @{
    Timestamp = Get-Date
    SubscriptionId = $SubscriptionId
    Reason = Read-Host "Reason for rollback"
    Impact = Read-Host "Impact description"
    NextSteps = Read-Host "Next steps"
}

$rollbackLog | ConvertTo-Json | Out-File "rollback-$SubscriptionId-$(Get-Date -Format 'yyyyMMdd-HHmmss').json"
```

---

## Phase 6: Migration & Remediation (Week 15-18)

### Step 6.1: Automated Remediation

```powershell
# Create remediation tasks for supported policies
$assignment = Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"

# Get policy definition reference IDs that support remediation
$remediablePolicies = @(
    "RequireStorageEncryption",
    "RequireDiagnosticLogs"
)

foreach ($policyRef in $remediablePolicies) {
    Write-Host "Creating remediation for: $policyRef" -ForegroundColor Cyan
    
    Start-AzPolicyRemediation `
        -Name "remediate-$policyRef-$(Get-Date -Format 'yyyyMMdd')" `
        -PolicyAssignmentId $assignment.ResourceId `
        -PolicyDefinitionReferenceId $policyRef `
        -AsJob
}

# Monitor remediation progress
Get-AzPolicyRemediation | Where-Object {$_.ProvisioningState -eq 'Running'} | Format-Table
```

### Step 6.2: Manual Remediation Tracking

```markdown
## Remediation Tracking Sheet

| Resource | Issue | Priority | Owner | Start Date | Target Date | Status | Notes |
|----------|-------|----------|-------|------------|-------------|--------|-------|
| vm-app1-prod-eus-01 | Wrong region | P1 | John | 2024-01-15 | 2024-01-20 | In Progress | Migration scheduled |
| st-data-prod-eus | Wrong region | P1 | Sarah | 2024-01-15 | 2024-01-22 | Planning | Requires app team coordination |
| subnet-web-tier | No NSG | P2 | Mike | 2024-01-18 | 2024-01-25 | Blocked | Awaiting firewall rules |
```

---

## Phase 7: Validation & Optimization (Week 18-20)

### Step 7.1: Comprehensive Compliance Scan

```powershell
# Final compliance validation
$allSubscriptions = Get-AzSubscription

$finalReport = @()

foreach ($sub in $allSubscriptions) {
    Set-AzContext -SubscriptionId $sub.Id
    
    # Trigger compliance scan
    Start-AzPolicyComplianceScan -AsJob
}

# Wait for scans to complete
Start-Sleep -Seconds 1800

foreach ($sub in $allSubscriptions) {
    $compliance = Get-AzPolicyState `
        -PolicyAssignmentName "pbmm-compliance-assignment" `
        -SubscriptionId $sub.Id
    
    $summary = $compliance | Group-Object ComplianceState | 
        Select-Object @{N='Subscription';E={$sub.Name}}, Name, Count
    
    $finalReport += $summary
}

$finalReport | Export-Csv -Path "final-compliance-report.csv" -NoTypeInformation

# Calculate overall compliance
$total = ($finalReport | Measure-Object -Property Count -Sum).Sum
$compliant = ($finalReport | Where-Object {$_.Name -eq 'Compliant'} | Measure-Object -Property Count -Sum).Sum
$compliancePercent = ($compliant / $total) * 100

Write-Host "Overall Compliance: $compliancePercent%" -ForegroundColor $(if($compliancePercent -ge 95){'Green'}else{'Yellow'})
```

### Step 7.2: Performance Optimization

```powershell
# Identify and optimize slow policies
$slowPolicies = Get-AzPolicyState -Filter "ComplianceState eq 'NonCompliant'" | 
    Group-Object PolicyDefinitionName | 
    Where-Object {$_.Count -gt 100} |
    Sort-Object Count -Descending

foreach ($policy in $slowPolicies) {
    Write-Host "Policy with high violation count: $($policy.Name) - $($policy.Count) violations"
    # Consider policy exclusions or adjustments
}
```

---

## Phase 8: Continuous Compliance (Ongoing)

### Step 8.1: Establish Monitoring Dashboard

```powershell
# Create Azure Dashboard for compliance monitoring
# (This would typically be done through Portal or ARM template)

# Create alert for compliance drift
$actionGroup = Get-AzActionGroup -ResourceGroupName "rg-shared-monitoring-prod-cc-01" -Name "ag-compliance-alerts"

# Alert when compliance drops below 95%
# Configure in Azure Monitor
```

### Step 8.2: Regular Review Cadence

```markdown
## Compliance Review Schedule

### Daily
- [ ] Review compliance dashboard
- [ ] Check for new policy violations
- [ ] Monitor remediation progress

### Weekly
- [ ] Review exception requests
- [ ] Update remediation tracking
- [ ] Team sync on blockers

### Monthly
- [ ] Executive compliance report
- [ ] Policy effectiveness review
- [ ] Update documentation

### Quarterly
- [ ] Security assessment
- [ ] Policy updates review
- [ ] Continuous authorization review
```

---

## Success Criteria Checklist

### Technical
- [ ] 95%+ compliance across all subscriptions
- [ ] All critical violations remediated
- [ ] All resources in Canadian regions
- [ ] Zero data residency violations
- [ ] All policies deployed and enforced
- [ ] Automated remediation configured
- [ ] Monitoring and alerting operational

### Business
- [ ] < 0.1% user-reported issues
- [ ] Zero unplanned outages during migration
- [ ] All SLAs maintained
- [ ] Application owners trained
- [ ] Runbooks documented

### Compliance
- [ ] Security assessment passed
- [ ] Authority to Operate (ATO) obtained
- [ ] Continuous monitoring plan approved
- [ ] All exceptions documented and approved
- [ ] Audit trail complete

---

## Lessons Learned Template

```markdown
## Post-Implementation Review

### What Went Well
- [Success 1]
- [Success 2]

### Challenges Faced
- [Challenge 1] - Resolution: [How it was resolved]
- [Challenge 2] - Resolution: [How it was resolved]

### Recommendations for Future
- [Recommendation 1]
- [Recommendation 2]

### Metrics
- Timeline variance: [X weeks ahead/behind]
- Budget variance: [X% under/over]
- Final compliance score: [X%]
- Number of exceptions: [X]
```

---

## Appendix: Common Brownfield Scenarios

### Scenario A: Legacy Applications Cannot be Modified

**Solution**: Policy exemption with compensating controls
```powershell
# Create policy exemption
New-AzPolicyExemption `
    -Name "legacy-app-exemption" `
    -PolicyAssignment (Get-AzPolicyAssignment -Name "pbmm-compliance-assignment") `
    -Scope "/subscriptions/xxx/resourceGroups/legacy-rg" `
    -ExemptionCategory "Waiver" `
    -Description "Legacy application - compensating controls documented in SSP" `
    -ExpiresOn (Get-Date).AddYears(1)
```

### Scenario B: Third-Party SaaS Integration Outside Canada

**Solution**: Document as external connection with security controls

### Scenario C: Budget Constraints Prevent Full Compliance

**Solution**: Phased approach with risk-based prioritization

---

**Congratulations!** You have successfully migrated your brownfield Azure environment to PBMM compliance.
