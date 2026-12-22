<#
.SYNOPSIS
    Deploys Canada Federal PBMM Regulatory Compliance policies to Azure

.DESCRIPTION
    This script deploys custom policy definitions and the PBMM initiative to an Azure subscription or management group.
    It includes policies for data residency, encryption, network segmentation, key management, and backup requirements.

.PARAMETER TargetScope
    The scope for policy deployment. Can be 'Subscription' or 'ManagementGroup'

.PARAMETER TargetId
    The ID of the subscription or management group

.PARAMETER LogAnalyticsWorkspaceId
    The full resource ID of the Log Analytics workspace for diagnostic logs

.PARAMETER AssignPolicies
    Switch to automatically assign the policy initiative after deployment

.EXAMPLE
    .\Deploy-PBMMPolicies.ps1 -TargetScope Subscription -TargetId "12345678-1234-1234-1234-123456789012" -LogAnalyticsWorkspaceId "/subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx"

.EXAMPLE
    .\Deploy-PBMMPolicies.ps1 -TargetScope ManagementGroup -TargetId "PBMM-MG" -LogAnalyticsWorkspaceId "/subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx" -AssignPolicies
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Subscription', 'ManagementGroup')]
    [string]$TargetScope,

    [Parameter(Mandatory = $true)]
    [string]$TargetId,

    [Parameter(Mandatory = $true)]
    [string]$LogAnalyticsWorkspaceId,

    [Parameter(Mandatory = $false)]
    [switch]$AssignPolicies
)

# Import required modules
Import-Module Az.Resources
Import-Module Az.PolicyInsights

# Set error action preference
$ErrorActionPreference = 'Stop'

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "PBMM Policy Deployment Script" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Authenticate to Azure if not already authenticated
$context = Get-AzContext
if (-not $context) {
    Write-Host "Connecting to Azure..." -ForegroundColor Yellow
    Connect-AzAccount
}

# Set the appropriate scope
if ($TargetScope -eq 'Subscription') {
    $scope = "/subscriptions/$TargetId"
    Set-AzContext -SubscriptionId $TargetId | Out-Null
    Write-Host "Target Scope: Subscription ($TargetId)" -ForegroundColor Green
}
else {
    $scope = "/providers/Microsoft.Management/managementGroups/$TargetId"
    Write-Host "Target Scope: Management Group ($TargetId)" -ForegroundColor Green
}

Write-Host ""

# Define custom policy definitions
$customPolicies = @(
    @{
        Name = "pbmm-network-segmentation"
        Path = "./custom-policies/network-segmentation-policy.json"
        DisplayName = "PBMM - Require Network Segmentation with NSGs"
    },
    @{
        Name = "pbmm-data-residency"
        Path = "./custom-policies/data-residency-policy.json"
        DisplayName = "PBMM - Require Canada Data Residency"
    },
    @{
        Name = "pbmm-encryption-in-transit"
        Path = "./custom-policies/encryption-in-transit-policy.json"
        DisplayName = "PBMM - Require TLS 1.2 or Higher"
    },
    @{
        Name = "pbmm-keyvault-security"
        Path = "./custom-policies/keyvault-security-policy.json"
        DisplayName = "PBMM - Require Key Vault Security Best Practices"
    },
    @{
        Name = "pbmm-backup-requirement"
        Path = "./custom-policies/backup-requirement-policy.json"
        DisplayName = "PBMM - Require Azure Backup for Virtual Machines"
    }
)

# Deploy custom policy definitions
Write-Host "Deploying Custom Policy Definitions..." -ForegroundColor Cyan
Write-Host "--------------------------------------" -ForegroundColor Cyan

foreach ($policy in $customPolicies) {
    Write-Host "Deploying: $($policy.DisplayName)" -ForegroundColor Yellow
    
    try {
        $policyDef = Get-Content -Path $policy.Path -Raw | ConvertFrom-Json
        
        if ($TargetScope -eq 'Subscription') {
            $result = New-AzPolicyDefinition `
                -Name $policy.Name `
                -DisplayName $policyDef.properties.displayName `
                -Description $policyDef.properties.description `
                -Policy ($policyDef.properties.policyRule | ConvertTo-Json -Depth 100) `
                -Parameter ($policyDef.properties.parameters | ConvertTo-Json -Depth 100) `
                -Mode $policyDef.properties.mode `
                -Metadata ($policyDef.properties.metadata | ConvertTo-Json -Depth 100) `
                -SubscriptionId $TargetId
        }
        else {
            $result = New-AzPolicyDefinition `
                -Name $policy.Name `
                -DisplayName $policyDef.properties.displayName `
                -Description $policyDef.properties.description `
                -Policy ($policyDef.properties.policyRule | ConvertTo-Json -Depth 100) `
                -Parameter ($policyDef.properties.parameters | ConvertTo-Json -Depth 100) `
                -Mode $policyDef.properties.mode `
                -Metadata ($policyDef.properties.metadata | ConvertTo-Json -Depth 100) `
                -ManagementGroupName $TargetId
        }
        
        Write-Host "  [OK] Successfully deployed" -ForegroundColor Green
    }
    catch {
        Write-Host "  [FAIL] Failed to deploy: $_" -ForegroundColor Red
    }
}

Write-Host ""

# Update the initiative definition with custom policy IDs
Write-Host "Preparing Policy Initiative..." -ForegroundColor Cyan
Write-Host "------------------------------" -ForegroundColor Cyan

$initiativePath = "./pbmm-policy-initiative.json"
$initiative = Get-Content -Path $initiativePath -Raw | ConvertFrom-Json

# Add custom policies to the initiative
$customPolicyRefs = @(
    @{
        policyDefinitionReferenceId = "NetworkSegmentation"
        policyDefinitionId = "$scope/providers/Microsoft.Authorization/policyDefinitions/pbmm-network-segmentation"
        parameters = @{
            effect = @{ value = "[parameters('effect')]" }
        }
    },
    @{
        policyDefinitionReferenceId = "DataResidency"
        policyDefinitionId = "$scope/providers/Microsoft.Authorization/policyDefinitions/pbmm-data-residency"
        parameters = @{
            effect = @{ value = "Deny" }
        }
    },
    @{
        policyDefinitionReferenceId = "EncryptionInTransit"
        policyDefinitionId = "$scope/providers/Microsoft.Authorization/policyDefinitions/pbmm-encryption-in-transit"
        parameters = @{
            effect = @{ value = "[parameters('effect')]" }
        }
    },
    @{
        policyDefinitionReferenceId = "KeyVaultSecurity"
        policyDefinitionId = "$scope/providers/Microsoft.Authorization/policyDefinitions/pbmm-keyvault-security"
        parameters = @{
            effect = @{ value = "[parameters('effect')]" }
        }
    },
    @{
        policyDefinitionReferenceId = "BackupRequirement"
        policyDefinitionId = "$scope/providers/Microsoft.Authorization/policyDefinitions/pbmm-backup-requirement"
        parameters = @{
            effect = @{ value = "AuditIfNotExists" }
        }
    }
)

# Append custom policies to the initiative
$initiative.properties.policyDefinitions += $customPolicyRefs

# Deploy the policy initiative
Write-Host "Deploying PBMM Policy Initiative..." -ForegroundColor Yellow

try {
    if ($TargetScope -eq 'Subscription') {
        $initiativeResult = New-AzPolicySetDefinition `
            -Name "pbmm-regulatory-compliance" `
            -DisplayName $initiative.properties.displayName `
            -Description $initiative.properties.description `
            -PolicyDefinition ($initiative.properties.policyDefinitions | ConvertTo-Json -Depth 100) `
            -Parameter ($initiative.properties.parameters | ConvertTo-Json -Depth 100) `
            -Metadata ($initiative.properties.metadata | ConvertTo-Json -Depth 100) `
            -SubscriptionId $TargetId
    }
    else {
        $initiativeResult = New-AzPolicySetDefinition `
            -Name "pbmm-regulatory-compliance" `
            -DisplayName $initiative.properties.displayName `
            -Description $initiative.properties.description `
            -PolicyDefinition ($initiative.properties.policyDefinitions | ConvertTo-Json -Depth 100) `
            -Parameter ($initiative.properties.parameters | ConvertTo-Json -Depth 100) `
            -Metadata ($initiative.properties.metadata | ConvertTo-Json -Depth 100) `
            -ManagementGroupName $TargetId
    }
    
    Write-Host "  [OK] Successfully deployed PBMM Initiative" -ForegroundColor Green
}
catch {
    Write-Host "  [FAIL] Failed to deploy initiative: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""

# Assign the policy initiative if requested
if ($AssignPolicies) {
    Write-Host "Assigning PBMM Policy Initiative..." -ForegroundColor Cyan
    Write-Host "-----------------------------------" -ForegroundColor Cyan
    
    $assignmentName = "pbmm-compliance-assignment"
    $assignmentDisplayName = "Canada Federal PBMM Compliance Assignment"
    
    $policyParameters = @{
        effect = "Audit"
        logAnalyticsWorkspaceId = $LogAnalyticsWorkspaceId
        retentionDays = 365
    }
    
    try {
        $assignment = New-AzPolicyAssignment `
            -Name $assignmentName `
            -DisplayName $assignmentDisplayName `
            -Scope $scope `
            -PolicySetDefinition $initiativeResult `
            -PolicyParameterObject $policyParameters `
            -Location "canadacentral" `
            -AssignIdentity
        
        Write-Host "  [OK] Successfully assigned PBMM Initiative" -ForegroundColor Green
        Write-Host "  Assignment ID: $($assignment.ResourceId)" -ForegroundColor Gray
        Write-Host ""
        Write-Host "  Note: A managed identity has been created for this assignment." -ForegroundColor Yellow
        Write-Host "  You may need to assign appropriate RBAC roles to this identity." -ForegroundColor Yellow
    }
    catch {
        Write-Host "  [FAIL] Failed to assign initiative: $_" -ForegroundColor Red
    }
}

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Review the deployed policies in Azure Portal" -ForegroundColor White
Write-Host "2. If not auto-assigned, manually assign the initiative" -ForegroundColor White
Write-Host "3. Configure managed identity permissions if using DeployIfNotExists policies" -ForegroundColor White
Write-Host "4. Monitor compliance status in Azure Policy Compliance dashboard" -ForegroundColor White
Write-Host "5. Review and remediate non-compliant resources" -ForegroundColor White
Write-Host ""
