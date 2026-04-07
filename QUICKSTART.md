# Quick Start Guide - PBMM Azure Compliance

This guide will help you deploy Canada Federal PBMM compliance policies to your Azure environment in under 30 minutes.

## Prerequisites Checklist

Before you begin, ensure you have:

- [ ] Azure subscription with appropriate permissions
- [ ] Owner or Policy Contributor role
- [ ] Log Analytics workspace in Canada Central or Canada East
- [ ] PowerShell 7+ OR Azure CLI 2.50+ installed
- [ ] 30 minutes of time

## Step-by-Step Deployment

### Step 1: Prepare Your Environment (5 minutes)

#### Get Your Log Analytics Workspace ID

```bash
# Using Azure CLI
az monitor log-analytics workspace show \
  --resource-group <your-rg> \
  --workspace-name <your-workspace> \
  --query id -o tsv
```

```powershell
# Using PowerShell
(Get-AzOperationalInsightsWorkspace -ResourceGroupName <your-rg> -Name <your-workspace>).ResourceId
```

**Save this value** - you'll need it for deployment.

---

### Step 2: Choose Your Deployment Method (1 minute)

Pick ONE of the following options:

**Option A: PowerShell** (Recommended for Windows)
- ✅ Best for Windows environments
- ✅ Rich error reporting
- ✅ Easy parameter handling

**Option B: Azure CLI / Bash** (Recommended for Linux/Mac)
- ✅ Best for Linux/Mac environments
- ✅ Works in Azure Cloud Shell
- ✅ Lightweight and fast

---

### Step 3: Deploy Policies (15 minutes)

#### Option A: PowerShell Deployment

```powershell
# 1. Navigate to the deployment directory
cd path\to\pbmm-azure-compliance

# 2. Run the deployment script
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "YOUR_SUBSCRIPTION_ID" `
    -LogAnalyticsWorkspaceId "YOUR_WORKSPACE_RESOURCE_ID" `
    -AssignPolicies

# Example:
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "12345678-1234-1234-1234-123456789012" `
    -LogAnalyticsWorkspaceId "/subscriptions/12345678-1234-1234-1234-123456789012/resourceGroups/monitoring-rg/providers/Microsoft.OperationalInsights/workspaces/pbmm-workspace" `
    -AssignPolicies
```

#### Option B: Azure CLI Deployment

```bash
# 1. Make the script executable
chmod +x deploy-pbmm-policies.sh

# 2. Run the deployment script
./deploy-pbmm-policies.sh \
    -s subscription \
    -i YOUR_SUBSCRIPTION_ID \
    -w YOUR_WORKSPACE_RESOURCE_ID \
    -a

# Example:
./deploy-pbmm-policies.sh \
    -s subscription \
    -i 12345678-1234-1234-1234-123456789012 \
    -w /subscriptions/12345678-1234-1234-1234-123456789012/resourceGroups/monitoring-rg/providers/Microsoft.OperationalInsights/workspaces/pbmm-workspace \
    -a
```

**What happens during deployment:**
1. ✓ Authenticates to Azure
2. ✓ Deploys 5 custom policy definitions
3. ✓ Creates the PBMM policy initiative
4. ✓ Assigns policies to your subscription (if -a flag used)
5. ✓ Creates managed identity for remediation

---

### Step 4: Configure Managed Identity (5 minutes)

The policy assignment creates a managed identity. Assign it the necessary permissions:

```powershell
# PowerShell
$assignment = Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"
New-AzRoleAssignment `
    -ObjectId $assignment.Identity.PrincipalId `
    -RoleDefinitionName "Contributor" `
    -Scope "/subscriptions/YOUR_SUBSCRIPTION_ID"
```

```bash
# Azure CLI
PRINCIPAL_ID=$(az policy assignment show \
    --name pbmm-compliance-assignment \
    --scope /subscriptions/YOUR_SUBSCRIPTION_ID \
    --query identity.principalId -o tsv)

az role assignment create \
    --assignee $PRINCIPAL_ID \
    --role Contributor \
    --scope /subscriptions/YOUR_SUBSCRIPTION_ID
```

---

### Step 5: Verify Deployment (5 minutes)

#### Check in Azure Portal

1. Navigate to **Azure Portal** → **Policy**
2. Click **Definitions**
3. Filter by **Type: Custom**
4. Verify you see:
   - ✓ PBMM - Require Network Segmentation with NSGs
   - ✓ PBMM - Require Canada Data Residency
   - ✓ PBMM - Require TLS 1.2 or Higher
   - ✓ PBMM - Require Key Vault Security Best Practices
   - ✓ PBMM - Require Azure Backup for Virtual Machines

5. Click **Assignments**
6. Verify **Canada Federal PBMM Compliance Assignment** exists

#### Trigger Initial Compliance Scan

```powershell
# PowerShell
Start-AzPolicyComplianceScan -AsJob
```

```bash
# Azure CLI
az policy state trigger-scan --no-wait
```

⏱️ **Note**: Initial scan takes 20-30 minutes

---

## Immediate Post-Deployment Actions

### Action 1: Review Compliance Dashboard

After 30 minutes, check compliance:

1. Go to **Azure Portal** → **Policy** → **Compliance**
2. Select **Canada Federal PBMM Compliance Assignment**
3. Review compliance percentage and non-compliant resources

### Action 2: Address Critical Violations

#### Data Residency Violations (Priority 1)

If any resources are outside Canada:
```powershell
# Identify resources outside Canada
Get-AzResource | Where-Object {$_.Location -notin @('canadacentral','canadaeast','global')} | 
    Select-Object Name, ResourceType, Location
```

**Action**: Migrate or delete these resources immediately.

#### Encryption Violations (Priority 1)

```powershell
# Check storage accounts without TLS 1.2
Get-AzStorageAccount | Where-Object {$_.MinimumTlsVersion -ne 'TLS1_2'} | 
    ForEach-Object {
        Set-AzStorageAccount -ResourceGroupName $_.ResourceGroupName `
            -Name $_.StorageAccountName `
            -MinimumTlsVersion TLS1_2
    }
```

---

## Common Deployment Issues

### Issue: "Insufficient permissions"

**Solution:**
```bash
# Check your current roles
az role assignment list --assignee $(az ad signed-in-user show --query id -o tsv) --scope /subscriptions/YOUR_SUBSCRIPTION_ID
```

You need one of:
- Owner
- Policy Contributor + Resource Policy Contributor

### Issue: "Policy definition not found"

**Solution:** Wait 2-3 minutes after deploying custom policies before deploying the initiative.

### Issue: "Managed identity cannot remediate"

**Solution:** Ensure you completed Step 4 (Configure Managed Identity).

---

## Testing Your Deployment

### Test 1: Data Residency Enforcement

Try to create a resource outside Canada:

```bash
# This should be DENIED by policy
az group create --name test-rg --location eastus
```

**Expected**: ❌ Denied by policy

### Test 2: Network Segmentation Audit

Create a subnet without NSG:

```bash
# This will be created but flagged as non-compliant
az network vnet subnet create \
    --resource-group test-rg \
    --vnet-name test-vnet \
    --name test-subnet \
    --address-prefix 10.0.1.0/24
```

**Expected**: ✓ Created, ⚠️ Marked non-compliant

---

## Next Steps

1. **Review Compliance Report** (Week 1)
   - Export compliance data
   - Identify remediation priorities
   - Create remediation plan

2. **Configure Exemptions** (Week 2)
   - Document legitimate exceptions
   - Create policy exemptions
   - Review exemption justifications

3. **Enable Remediation** (Week 3)
   - Test remediation tasks in dev environment
   - Deploy remediation to production
   - Monitor remediation results

4. **Establish Governance** (Ongoing)
   - Weekly compliance reviews
   - Monthly policy updates
   - Quarterly security assessments

---

## Quick Reference Commands

### Check Compliance Status
```powershell
Get-AzPolicyState -PolicyAssignmentName "pbmm-compliance-assignment" | 
    Group-Object ComplianceState | 
    Select-Object Name, Count
```

### Export Compliance Report
```powershell
Get-AzPolicyState -PolicyAssignmentName "pbmm-compliance-assignment" -Filter "ComplianceState eq 'NonCompliant'" | 
    Export-Csv -Path "compliance-report-$(Get-Date -Format 'yyyy-MM-dd').csv" -NoTypeInformation
```

### Create Remediation Task
```powershell
Start-AzPolicyRemediation `
    -Name "remediate-storage-encryption" `
    -PolicyAssignmentId (Get-AzPolicyAssignment -Name "pbmm-compliance-assignment").ResourceId `
    -PolicyDefinitionReferenceId "RequireStorageEncryption"
```

---

## Support Resources

- 📖 [Full Documentation](README.md)
- 🗺️ [Compliance Mapping](COMPLIANCE-MAPPING.md)
- 🔧 [Parameter Template](parameters.template.json)
- 🇨🇦 [PBMM Control Profile](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)

---

## Success Checklist

After completing this guide, you should have:

- [x] Deployed all custom policy definitions
- [x] Created PBMM policy initiative
- [x] Assigned policies to subscription
- [x] Configured managed identity permissions
- [x] Initiated compliance scan
- [x] Reviewed initial compliance results
- [x] Addressed critical violations
- [x] Documented deployment details

**Congratulations!** Your Azure environment is now protected with PBMM compliance policies.

---

**Estimated Total Time**: 30 minutes
**Difficulty Level**: Intermediate
**Required Role**: Owner or Policy Contributor
