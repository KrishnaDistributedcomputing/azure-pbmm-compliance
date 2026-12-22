# Greenfield PBMM Deployment Guide

## Overview

This guide provides a complete step-by-step process for implementing Canada Federal PBMM compliance in a **new** Azure environment with no existing resources.

**Timeline**: 8-12 weeks for technical implementation
**Team Size**: 3-5 people (Security Architect, Cloud Engineer, Compliance Specialist, Network Engineer, DevOps Engineer)

---

## Table of Contents

1. [Pre-Deployment Planning (Week 1-2)](#phase-1-pre-deployment-planning)
2. [Foundation Setup (Week 3-4)](#phase-2-foundation-setup)
3. [Network Architecture (Week 4-5)](#phase-3-network-architecture)
4. [Security Controls (Week 5-6)](#phase-4-security-controls)
5. [Policy Deployment (Week 6-7)](#phase-5-policy-deployment)
6. [Monitoring & Logging (Week 7-8)](#phase-6-monitoring--logging)
7. [Validation & Testing (Week 8-10)](#phase-7-validation--testing)
8. [Documentation & Authorization (Week 10-12)](#phase-8-documentation--authorization)

---

## Phase 1: Pre-Deployment Planning (Week 1-2)

### Step 1.1: Establish Governance Structure

#### Define Team Roles

| Role | Responsibilities | Required Skills |
|------|------------------|-----------------|
| **Project Sponsor** | Executive approval, budget | Senior management |
| **Security Architect** | Security design, control selection | PBMM, ITSG-33, Azure Security |
| **Cloud Engineer** | Azure implementation | Azure architecture, IaC |
| **Compliance Specialist** | Documentation, assessment coordination | PBMM, compliance frameworks |
| **Network Engineer** | Network design and implementation | Azure networking, security |
| **DevOps Engineer** | Automation, CI/CD pipelines | Azure DevOps, Terraform/Bicep |

#### Create RACI Matrix

```
Activity                    | Sponsor | Sec Arch | Cloud Eng | Compliance | Network Eng | DevOps
---------------------------|---------|----------|-----------|------------|-------------|--------
Architecture Design        | A       | R        | C         | I          | C           | I
Policy Implementation      | A       | R        | R         | C          | I           | C
Network Configuration      | A       | C        | C         | I          | R           | I
Documentation              | A       | C        | I         | R          | I           | I
Security Assessment        | A       | R        | C         | R          | C           | I

R = Responsible, A = Accountable, C = Consulted, I = Informed
```

### Step 1.2: Conduct Initial Risk Assessment

#### Create Risk Register

```markdown
| Risk ID | Description | Likelihood | Impact | Mitigation |
|---------|-------------|------------|--------|------------|
| R-001 | Budget overrun | Medium | High | Monthly budget reviews, phased approach |
| R-002 | Skills gap in PBMM | High | Medium | Training, external consultants |
| R-003 | Timeline delays | Medium | Medium | Buffer time, agile approach |
| R-004 | Scope creep | High | High | Strict change control |
| R-005 | Failed security assessment | Low | High | Pre-assessment testing, external review |
```

#### Define System Boundaries

Document what will be in scope:
- [ ] Azure subscription(s)
- [ ] Management groups structure
- [ ] Workload types (VMs, PaaS, containers)
- [ ] Data classification levels
- [ ] User types and access patterns
- [ ] Integration points with on-premises or other clouds

### Step 1.3: Design Management Group Hierarchy

```
Tenant Root Group
│
├── PBMM-Production
│   ├── Workload-1
│   ├── Workload-2
│   └── Shared-Services
│
├── PBMM-NonProduction
│   ├── Development
│   ├── Testing
│   └── UAT
│
└── Sandbox
    └── Experiments
```

**Deployment Script:**
```powershell
# Create management group hierarchy
New-AzManagementGroup -GroupName "PBMM-Production" -ParentId "/providers/Microsoft.Management/managementGroups/ROOT"
New-AzManagementGroup -GroupName "PBMM-NonProduction" -ParentId "/providers/Microsoft.Management/managementGroups/ROOT"
New-AzManagementGroup -GroupName "Workload-1" -ParentId "/providers/Microsoft.Management/managementGroups/PBMM-Production"
New-AzManagementGroup -GroupName "Shared-Services" -ParentId "/providers/Microsoft.Management/managementGroups/PBMM-Production"
```

### Step 1.4: Establish Naming Conventions

**Resource Naming Standard:**
```
<resource-type>-<workload>-<environment>-<region>-<instance>

Examples:
- vnet-finance-prod-cc-01 (Virtual Network)
- vm-finance-prod-cc-web01 (Virtual Machine)
- kv-finance-prod-cc-01 (Key Vault)
- law-shared-prod-cc-01 (Log Analytics Workspace)
```

**Tagging Standard:**
```json
{
  "Environment": "Production|NonProduction|Sandbox",
  "Workload": "Finance|HR|Operations",
  "DataClassification": "Protected-B|Protected-A|Unclassified",
  "CostCenter": "12345",
  "Owner": "email@department.gc.ca",
  "BusinessUnit": "Finance",
  "ComplianceFramework": "PBMM",
  "BackupPolicy": "Daily|Weekly|None",
  "MaintenanceWindow": "Sunday-02:00-06:00"
}
```

### Step 1.5: Prepare Budget and Procurement

#### Estimated Monthly Costs (100 VMs, 50 users)

| Component | Monthly Cost (CAD) | Annual Cost (CAD) |
|-----------|-------------------|-------------------|
| Virtual Machines | $15,000 | $180,000 |
| Storage | $2,000 | $24,000 |
| Networking | $1,500 | $18,000 |
| Log Analytics | $3,000 | $36,000 |
| Microsoft Defender for Cloud | $2,500 | $30,000 |
| Azure Backup | $1,000 | $12,000 |
| Key Vault | $500 | $6,000 |
| Azure Firewall | $2,000 | $24,000 |
| **Total** | **$27,500** | **$330,000** |

**Additional One-Time Costs:**
- Security assessment: $50,000 - $100,000
- Training: $10,000 - $25,000
- Consulting: $75,000 - $150,000

---

## Phase 2: Foundation Setup (Week 3-4)

### Step 2.1: Create Azure Subscriptions

#### Subscription Strategy

```
Management Group: PBMM-Production
├── Subscription: prod-shared-services (Shared resources)
├── Subscription: prod-workload-finance (Finance workload)
└── Subscription: prod-workload-hr (HR workload)

Management Group: PBMM-NonProduction
├── Subscription: nonprod-development
└── Subscription: nonprod-testing
```

**Create Subscriptions:**
```bash
# Using Azure CLI
az account create \
  --offer-type MS-AZR-0017P \
  --display-name "prod-shared-services" \
  --billing-account-name "YOUR_BILLING_ACCOUNT"

# Move to management group
az account management-group subscription add \
  --name "PBMM-Production" \
  --subscription "prod-shared-services"
```

### Step 2.2: Configure Azure AD for PBMM

#### Enable Azure AD Premium P2
Required for:
- Conditional Access policies
- Privileged Identity Management (PIM)
- Identity Protection
- Access reviews

```powershell
# Verify Azure AD Premium features
Get-AzureADSubscribedSku | Select-Object Sku*, ConsumedUnits, PrepaidUnits | Format-List
```

#### Create Security Groups

```powershell
# Create PBMM security groups
$groups = @(
    @{Name="PBMM-GlobalAdmins"; Description="Global administrators for PBMM environment"},
    @{Name="PBMM-SecurityAdmins"; Description="Security administrators"},
    @{Name="PBMM-NetworkAdmins"; Description="Network administrators"},
    @{Name="PBMM-ReadOnly"; Description="Read-only access to PBMM resources"},
    @{Name="PBMM-Developers"; Description="Application developers"},
    @{Name="PBMM-Operators"; Description="Operations team"}
)

foreach ($group in $groups) {
    New-AzureADGroup `
        -DisplayName $group.Name `
        -Description $group.Description `
        -SecurityEnabled $true `
        -MailEnabled $false `
        -MailNickName $group.Name
}
```

#### Configure MFA (Required for PBMM)

```powershell
# Enable MFA for all admin accounts (example using Conditional Access)
$conditions = New-Object -TypeName Microsoft.Open.MSGraph.Model.ConditionalAccessConditionSet
$conditions.Users = New-Object -TypeName Microsoft.Open.MSGraph.Model.ConditionalAccessUserCondition
$conditions.Users.IncludeGroups = @("PBMM-GlobalAdmins","PBMM-SecurityAdmins")

$controls = New-Object -TypeName Microsoft.Open.MSGraph.Model.ConditionalAccessGrantControls
$controls.BuiltInControls = @("mfa")
$controls.Operator = "OR"

New-AzureADMSConditionalAccessPolicy `
    -DisplayName "PBMM-RequireMFA-Admins" `
    -State "Enabled" `
    -Conditions $conditions `
    -GrantControls $controls
```

#### Configure Privileged Identity Management (PIM)

```powershell
# Enable PIM for subscription roles
$subscription = Get-AzSubscription -SubscriptionName "prod-shared-services"

# Configure eligible assignment (just-in-time access)
New-AzRoleEligibilityScheduleRequest `
    -Name (New-Guid).Guid `
    -Scope "/subscriptions/$($subscription.Id)" `
    -PrincipalId "USER_OBJECT_ID" `
    -RoleDefinitionId "OWNER_ROLE_ID" `
    -RequestType "AdminAssign" `
    -ScheduleInfo @{
        StartDateTime = Get-Date
        Expiration = @{
            Type = "AfterDuration"
            Duration = "P90D"  # 90 days
        }
    }
```

### Step 2.3: Create Shared Services Infrastructure

#### Deploy Log Analytics Workspace

```powershell
# Create resource group
New-AzResourceGroup `
    -Name "rg-shared-monitoring-prod-cc-01" `
    -Location "canadacentral" `
    -Tag @{
        Environment="Production"
        Workload="Shared-Services"
        DataClassification="Protected-B"
        ComplianceFramework="PBMM"
    }

# Create Log Analytics workspace
New-AzOperationalInsightsWorkspace `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -Name "law-shared-prod-cc-01" `
    -Location "canadacentral" `
    -Sku "PerGB2018" `
    -RetentionInDays 365  # PBMM requires minimum 365 days

# Enable solutions
Set-AzOperationalInsightsIntelligencePack `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -WorkspaceName "law-shared-prod-cc-01" `
    -IntelligencePackName "Security" `
    -Enabled $true

Set-AzOperationalInsightsIntelligencePack `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -WorkspaceName "law-shared-prod-cc-01" `
    -IntelligencePackName "AzureActivity" `
    -Enabled $true
```

#### Deploy Azure Key Vault

```powershell
# Create Key Vault with PBMM settings
New-AzKeyVault `
    -ResourceGroupName "rg-shared-security-prod-cc-01" `
    -Name "kv-shared-prod-cc-01" `
    -Location "canadacentral" `
    -EnabledForDiskEncryption `
    -EnabledForDeployment `
    -EnabledForTemplateDeployment `
    -EnableSoftDelete `
    -EnablePurgeProtection `
    -SoftDeleteRetentionInDays 90 `
    -Sku "Premium"  # HSM-backed keys

# Disable public network access (PBMM requirement)
Update-AzKeyVault `
    -ResourceGroupName "rg-shared-security-prod-cc-01" `
    -Name "kv-shared-prod-cc-01" `
    -PublicNetworkAccess "Disabled"

# Configure network rules
Update-AzKeyVaultNetworkRuleSet `
    -ResourceGroupName "rg-shared-security-prod-cc-01" `
    -Name "kv-shared-prod-cc-01" `
    -DefaultAction "Deny" `
    -Bypass "AzureServices"
```

#### Deploy Recovery Services Vault

```powershell
# Create Recovery Services Vault
New-AzRecoveryServicesVault `
    -ResourceGroupName "rg-shared-backup-prod-cc-01" `
    -Name "rsv-shared-prod-cc-01" `
    -Location "canadacentral"

# Set backup properties
$vault = Get-AzRecoveryServicesVault -ResourceGroupName "rg-shared-backup-prod-cc-01" -Name "rsv-shared-prod-cc-01"
Set-AzRecoveryServicesBackupProperty `
    -Vault $vault `
    -BackupStorageRedundancy "GeoRedundant"  # Replicate to Canada East

# Set vault context for subsequent operations
Set-AzRecoveryServicesVaultContext -Vault $vault
```

---

## Phase 3: Network Architecture (Week 4-5)

### Step 3.1: Design Hub-Spoke Topology

```
Hub VNet (Shared Services)
├── GatewaySubnet (VPN/ExpressRoute)
├── AzureFirewallSubnet
├── AzureBastionSubnet
└── ManagementSubnet (Jump boxes, tools)

Spoke VNet 1 (Workload: Finance)
├── WebTier-Subnet
├── AppTier-Subnet
└── DataTier-Subnet

Spoke VNet 2 (Workload: HR)
├── WebTier-Subnet
├── AppTier-Subnet
└── DataTier-Subnet
```

### Step 3.2: Implement Hub VNet

```powershell
# Create Hub VNet
$hubVnet = New-AzVirtualNetwork `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "vnet-hub-prod-cc-01" `
    -Location "canadacentral" `
    -AddressPrefix "10.0.0.0/16"

# Create subnets
Add-AzVirtualNetworkSubnetConfig `
    -Name "GatewaySubnet" `
    -VirtualNetwork $hubVnet `
    -AddressPrefix "10.0.0.0/27"

Add-AzVirtualNetworkSubnetConfig `
    -Name "AzureFirewallSubnet" `
    -VirtualNetwork $hubVnet `
    -AddressPrefix "10.0.1.0/26"

Add-AzVirtualNetworkSubnetConfig `
    -Name "AzureBastionSubnet" `
    -VirtualNetwork $hubVnet `
    -AddressPrefix "10.0.2.0/27"

Add-AzVirtualNetworkSubnetConfig `
    -Name "ManagementSubnet" `
    -VirtualNetwork $hubVnet `
    -AddressPrefix "10.0.3.0/24"

$hubVnet | Set-AzVirtualNetwork
```

### Step 3.3: Deploy Azure Firewall

```powershell
# Create public IP for Azure Firewall
$firewallPip = New-AzPublicIpAddress `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "pip-azfw-prod-cc-01" `
    -Location "canadacentral" `
    -AllocationMethod "Static" `
    -Sku "Standard"

# Deploy Azure Firewall
$firewall = New-AzFirewall `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "azfw-hub-prod-cc-01" `
    -Location "canadacentral" `
    -VirtualNetwork $hubVnet `
    -PublicIpAddress $firewallPip `
    -Sku AZFW_VNet `
    -Tier Standard

# Enable DNS proxy
$firewall.DNSEnableProxy = $true
$firewall | Set-AzFirewall

# Create firewall policy (deny all by default - PBMM requirement)
$firewallPolicy = New-AzFirewallPolicy `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "fwpol-hub-prod-cc-01" `
    -Location "canadacentral" `
    -ThreatIntelMode "Deny"

# Associate policy with firewall
$firewall.FirewallPolicy = $firewallPolicy.Id
$firewall | Set-AzFirewall
```

### Step 3.4: Deploy Azure Bastion

```powershell
# Create public IP for Azure Bastion
$bastionPip = New-AzPublicIpAddress `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "pip-bastion-prod-cc-01" `
    -Location "canadacentral" `
    -AllocationMethod "Static" `
    -Sku "Standard"

# Deploy Azure Bastion
New-AzBastion `
    -ResourceGroupName "rg-shared-network-prod-cc-01" `
    -Name "bastion-hub-prod-cc-01" `
    -PublicIpAddress $bastionPip `
    -VirtualNetwork $hubVnet `
    -Sku "Standard"  # Standard SKU for PBMM features
```

### Step 3.5: Create Spoke VNets and Peering

```powershell
# Create Spoke VNet for Finance workload
$spokeVnet = New-AzVirtualNetwork `
    -ResourceGroupName "rg-finance-network-prod-cc-01" `
    -Name "vnet-finance-prod-cc-01" `
    -Location "canadacentral" `
    -AddressPrefix "10.1.0.0/16"

# Add subnets with NSGs
$webNsg = New-AzNetworkSecurityGroup `
    -ResourceGroupName "rg-finance-network-prod-cc-01" `
    -Name "nsg-finance-web-prod-cc-01" `
    -Location "canadacentral"

Add-AzVirtualNetworkSubnetConfig `
    -Name "WebTier-Subnet" `
    -VirtualNetwork $spokeVnet `
    -AddressPrefix "10.1.1.0/24" `
    -NetworkSecurityGroup $webNsg

$spokeVnet | Set-AzVirtualNetwork

# Create VNet peering (Hub to Spoke)
Add-AzVirtualNetworkPeering `
    -Name "hub-to-finance" `
    -VirtualNetwork $hubVnet `
    -RemoteVirtualNetworkId $spokeVnet.Id `
    -AllowForwardedTraffic `
    -AllowGatewayTransit

# Create VNet peering (Spoke to Hub)
Add-AzVirtualNetworkPeering `
    -Name "finance-to-hub" `
    -VirtualNetwork $spokeVnet `
    -RemoteVirtualNetworkId $hubVnet.Id `
    -AllowForwardedTraffic `
    -UseRemoteGateways
```

### Step 3.6: Configure Network Security Groups (NSGs)

```powershell
# Create NSG rules for web tier (example)
$webNsg = Get-AzNetworkSecurityGroup `
    -ResourceGroupName "rg-finance-network-prod-cc-01" `
    -Name "nsg-finance-web-prod-cc-01"

# Deny all inbound by default, then allow specific traffic
$webNsg | Add-AzNetworkSecurityRuleConfig `
    -Name "Allow-HTTPS-Inbound" `
    -Access "Allow" `
    -Protocol "Tcp" `
    -Direction "Inbound" `
    -Priority 100 `
    -SourceAddressPrefix "AzureLoadBalancer" `
    -SourcePortRange "*" `
    -DestinationAddressPrefix "*" `
    -DestinationPortRange "443"

$webNsg | Add-AzNetworkSecurityRuleConfig `
    -Name "Deny-All-Inbound" `
    -Access "Deny" `
    -Protocol "*" `
    -Direction "Inbound" `
    -Priority 4096 `
    -SourceAddressPrefix "*" `
    -SourcePortRange "*" `
    -DestinationAddressPrefix "*" `
    -DestinationPortRange "*"

$webNsg | Set-AzNetworkSecurityGroup

# Enable NSG flow logs for monitoring
$storageAccount = Get-AzStorageAccount -ResourceGroupName "rg-shared-monitoring-prod-cc-01" -Name "stflowlogsprodcc01"
$workspace = Get-AzOperationalInsightsWorkspace -ResourceGroupName "rg-shared-monitoring-prod-cc-01" -Name "law-shared-prod-cc-01"

Set-AzNetworkWatcherFlowLog `
    -Name "flowlog-nsg-finance-web" `
    -NetworkWatcher (Get-AzNetworkWatcher -Name "NetworkWatcher_canadacentral") `
    -TargetResourceId $webNsg.Id `
    -StorageId $storageAccount.Id `
    -Enabled $true `
    -RetentionInDays 365 `
    -EnableTrafficAnalytics `
    -WorkspaceResourceId $workspace.ResourceId `
    -WorkspaceId $workspace.CustomerId
```

---

## Phase 4: Security Controls (Week 5-6)

### Step 4.1: Enable Microsoft Defender for Cloud

```powershell
# Enable Defender for all resource types (PBMM requirement)
$pricingTiers = @(
    "VirtualMachines",
    "SqlServers",
    "AppServices",
    "StorageAccounts",
    "SqlServerVirtualMachines",
    "KubernetesService",
    "ContainerRegistry",
    "KeyVaults",
    "Dns",
    "Arm"
)

foreach ($tier in $pricingTiers) {
    Set-AzSecurityPricing `
        -Name $tier `
        -PricingTier "Standard"
}

# Configure email notifications
Set-AzSecurityContact `
    -Name "default1" `
    -Email "security@department.gc.ca" `
    -Phone "+1-555-0123" `
    -AlertAdmin `
    -NotifyOnAlert
```

### Step 4.2: Configure Diagnostic Settings

```powershell
# Create diagnostic settings for activity logs
$workspace = Get-AzOperationalInsightsWorkspace `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -Name "law-shared-prod-cc-01"

$subscriptionId = (Get-AzContext).Subscription.Id

$logCategories = @(
    "Administrative",
    "Security",
    "ServiceHealth",
    "Alert",
    "Recommendation",
    "Policy",
    "Autoscale",
    "ResourceHealth"
)

$logs = $logCategories | ForEach-Object {
    New-AzDiagnosticSettingLogSettingsObject -Category $_ -Enabled $true
}

New-AzDiagnosticSetting `
    -Name "diag-activity-logs" `
    -ResourceId "/subscriptions/$subscriptionId" `
    -WorkspaceId $workspace.ResourceId `
    -Log $logs
```

---

## Phase 5: Policy Deployment (Week 6-7)

### Step 5.1: Deploy PBMM Policies

```powershell
# Clone this repository or download files
# Navigate to the deployment directory

# Deploy policies at management group level for inheritance
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope ManagementGroup `
    -TargetId "PBMM-Production" `
    -LogAnalyticsWorkspaceId $workspace.ResourceId `
    -AssignPolicies

# Verify deployment
Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"
Get-AzPolicyDefinition -Custom | Where-Object {$_.Properties.DisplayName -like "PBMM*"}
```

### Step 5.2: Create Custom Policies for Organizational Requirements

Example: Require specific tags on all resources

```powershell
$policyRule = @"
{
  "if": {
    "anyOf": [
      {
        "field": "tags['DataClassification']",
        "exists": "false"
      },
      {
        "field": "tags['Owner']",
        "exists": "false"
      }
    ]
  },
  "then": {
    "effect": "deny"
  }
}
"@

New-AzPolicyDefinition `
    -Name "require-pbmm-tags" `
    -DisplayName "Require PBMM Tags" `
    -Policy $policyRule `
    -ManagementGroupName "PBMM-Production"
```

---

## Phase 6: Monitoring & Logging (Week 7-8)

### Step 6.1: Configure Azure Sentinel

```powershell
# Enable Azure Sentinel on Log Analytics workspace
Install-Module -Name Az.SecurityInsights -Force

Set-AzSentinelWorkspace `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -WorkspaceName "law-shared-prod-cc-01"

# Enable data connectors
# Azure Activity connector
# Azure AD connector  
# Microsoft Defender for Cloud connector
# Office 365 connector (if applicable)
```

### Step 6.2: Create Alert Rules

```powershell
# Create action group for notifications
$actionGroup = New-AzActionGroup `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -Name "ag-security-alerts-prod" `
    -ShortName "SecAlerts" `
    -EmailReceiver @{
        Name = "SecurityTeam"
        EmailAddress = "security@department.gc.ca"
    }

# Create alert rule for failed login attempts
$condition = New-AzMetricAlertRuleV2Criteria `
    -MetricName "FailedLoginAttempts" `
    -TimeAggregation "Total" `
    -Operator "GreaterThan" `
    -Threshold 5

Add-AzMetricAlertRuleV2 `
    -ResourceGroupName "rg-shared-monitoring-prod-cc-01" `
    -Name "alert-failed-logins" `
    -Description "Alert on multiple failed login attempts" `
    -Severity 2 `
    -WindowSize (New-TimeSpan -Minutes 5) `
    -Frequency (New-TimeSpan -Minutes 1) `
    -TargetResourceId $workspace.ResourceId `
    -Condition $condition `
    -ActionGroupId $actionGroup.Id
```

---

## Phase 7: Validation & Testing (Week 8-10)

### Quick Validation (15 minutes)

Use this quick check immediately after deployment to confirm core PBMM controls are active.

#### Inputs

- Subscription ID
- Policy assignment name (default: `pbmm-compliance-assignment`)
- One representative workload resource group

#### 15-Minute Checklist

1. Confirm policy assignment exists and is enforcing.
2. Confirm no non-Canada resource locations.
3. Confirm secure transport settings (HTTPS/TLS) on storage.
4. Confirm logging workspace exists in Canada region.
5. Confirm restricted ingress posture for public-facing apps.

```bash
# Set context
SUBSCRIPTION_ID="<subscription-id>"
ASSIGNMENT_NAME="pbmm-compliance-assignment"
WORKSPACE_RG="<monitoring-rg>"
WORKSPACE_NAME="<log-analytics-workspace>"

az account set --subscription "$SUBSCRIPTION_ID"

echo "1) Policy assignment"
az policy assignment show --name "$ASSIGNMENT_NAME" --query "{name:name,enforcementMode:enforcementMode,scope:scope}" -o table

echo "2) Non-Canada resources (should be empty)"
az resource list --query "[?location!=null && !starts_with(to_string(location),'canada')].{name:name,location:location,type:type}" -o table

echo "3) Storage HTTPS/TLS"
az storage account list --query "[].{name:name,httpsOnly:enableHttpsTrafficOnly,minTls:minTlsVersion}" -o table

echo "4) Log Analytics workspace"
az monitor log-analytics workspace show --resource-group "$WORKSPACE_RG" --workspace-name "$WORKSPACE_NAME" --query "{name:name,location:location,retentionInDays:retentionInDays}" -o table

echo "5) App ingress posture"
az webapp list --query "[].{name:name,rg:resourceGroup,host:defaultHostName,state:state}" -o table
```

#### Pass/Fail Criteria

- Pass:
    - Policy assignment found with `enforcementMode` = `Default`
    - No non-Canada resources listed
    - Storage accounts show HTTPS enforced and approved TLS minimum
    - Log Analytics workspace present in Canada region
    - App ingress restrictions align with your architecture (for example, gateway-only)
- Fail:
    - Any check above is missing or misconfigured; open remediation tasks before go-live

### Step 7.1: Compliance Validation

```powershell
# Run compliance scan
Start-AzPolicyComplianceScan -AsJob

# Wait for scan to complete (20-30 minutes)
Start-Sleep -Seconds 1800

# Generate compliance report
$compliance = Get-AzPolicyState `
    -PolicyAssignmentName "pbmm-compliance-assignment" `
    -Filter "ComplianceState eq 'NonCompliant'"

$compliance | Export-Csv -Path "pbmm-compliance-report.csv" -NoTypeInformation

# Check overall compliance percentage
$total = (Get-AzPolicyState -PolicyAssignmentName "pbmm-compliance-assignment").Count
$compliant = (Get-AzPolicyState -PolicyAssignmentName "pbmm-compliance-assignment" -Filter "ComplianceState eq 'Compliant'").Count
$compliancePercentage = ($compliant / $total) * 100

Write-Host "Overall Compliance: $compliancePercentage%"
```

### Step 7.2: Security Testing

1. **Penetration Testing** (External vendor)
2. **Vulnerability Scanning** (Microsoft Defender for Cloud)
3. **Configuration Review** (Azure Security Benchmark)
4. **Access Control Testing** (PIM, Conditional Access)
5. **Disaster Recovery Testing** (Backup/restore validation)

### Step 7.3: Customer Validation Runbook (Evidence-Based)

Use this runbook to validate the deployment end-to-end and collect evidence for audit or ATO packages.

#### Validation Prerequisites

- Azure CLI installed and logged in (`az login`)
- Access to the target subscription (`Reader` minimum, `Security Reader` recommended)
- PowerShell 7+ or Bash shell
- Names of deployed resources (policy assignment, Log Analytics workspace, workload resource groups)

#### 1. Validate Policy Assignment Exists and Is Active

```bash
# Replace values
SUBSCRIPTION_ID="<subscription-id>"
ASSIGNMENT_NAME="pbmm-compliance-assignment"

az account set --subscription "$SUBSCRIPTION_ID"

az policy assignment show \
    --name "$ASSIGNMENT_NAME" \
    --query "{name:name, scope:scope, enforcementMode:enforcementMode}" \
    --output table
```

Expected result:
- Assignment is returned successfully
- `enforcementMode` is `Default` (not `DoNotEnforce`)

#### 2. Validate Compliance Score and Non-Compliant Resources

```bash
ASSIGNMENT_ID=$(az policy assignment show \
    --name "$ASSIGNMENT_NAME" \
    --query id -o tsv)

az policy state summarize \
    --management-group "" \
    --query "policyAssignments[?policyAssignmentId=='$ASSIGNMENT_ID'].[policyAssignmentName,results.nonCompliantResources,results.nonCompliantPolicies]" \
    --output table

az policy state list \
    --policy-assignment "$ASSIGNMENT_ID" \
    --filter "complianceState eq 'NonCompliant'" \
    --top 50 \
    --query "[].{resourceId:resourceId, policy:policyDefinitionName, reason:complianceReasonCode}" \
    --output table
```

Expected result:
- Non-compliant count trends to zero after remediation
- Remaining findings are documented with owners and target dates

#### 3. Validate Data Residency (Canada Regions Only)

```bash
az resource list \
    --query "[?location!=null && !starts_with(to_string(location),'canada')].{name:name,type:type,location:location,resourceGroup:resourceGroup}" \
    --output table
```

Expected result:
- No resources appear in the output table

#### 4. Validate Encryption and Transport Security

```bash
# Storage: secure transfer required should be true
az storage account list \
    --query "[].{name:name, rg:resourceGroup, httpsOnly:enableHttpsTrafficOnly, minTls:minTlsVersion}" \
    --output table

# Key Vault: soft delete and purge protection
az keyvault list \
    --query "[].{name:name, rg:resourceGroup, softDelete:properties.enableSoftDelete, purgeProtection:properties.enablePurgeProtection}" \
    --output table
```

Expected result:
- Storage accounts enforce HTTPS and approved TLS minimum
- Key Vault soft delete and purge protection are enabled

#### 5. Validate Network Access Controls

```bash
# App Services should not allow unrestricted public access when private ingress is required
az webapp list \
    --query "[].{name:name, rg:resourceGroup, state:state, defaultHostName:defaultHostName}" \
    --output table

# Optional: verify access restrictions per app
az webapp config access-restriction show \
    --resource-group "<resource-group>" \
    --name "<webapp-name>" \
    --output json
```

Expected result:
- Direct public access is denied where required
- Only approved ingress paths (for example, Application Gateway or private endpoints) are allowed

#### 6. Validate Monitoring and Logging Coverage

```bash
WORKSPACE_RG="<monitoring-rg>"
WORKSPACE_NAME="<log-analytics-workspace>"

az monitor log-analytics workspace show \
    --resource-group "$WORKSPACE_RG" \
    --workspace-name "$WORKSPACE_NAME" \
    --query "{name:name, retentionInDays:retentionInDays, location:location}" \
    --output table

az monitor diagnostic-settings list \
    --resource "<resource-id>" \
    --output table
```

Expected result:
- Log Analytics workspace exists in a Canada region
- Required diagnostic settings are enabled on in-scope resources

#### 7. Validate Identity and Privileged Access Controls

```bash
# Example checks (Graph permissions required for some commands)
az role assignment list \
    --scope "/subscriptions/$SUBSCRIPTION_ID" \
    --query "[?roleDefinitionName=='Owner' || roleDefinitionName=='User Access Administrator'].{principalName:principalName, role:roleDefinitionName}" \
    --output table
```

Expected result:
- Privileged roles are limited to approved admin groups
- PIM/JIT workflow is documented and enforced

#### 8. Export Validation Evidence for Audit Package

```bash
mkdir -p pbmm-validation-evidence

az policy state list --policy-assignment "$ASSIGNMENT_ID" -o json > pbmm-validation-evidence/policy-states.json
az resource list -o json > pbmm-validation-evidence/resource-inventory.json
az advisor recommendation list -o json > pbmm-validation-evidence/advisor-recommendations.json

# Optional: save screenshots of portal views
# - Policy compliance dashboard
# - Microsoft Defender for Cloud regulatory compliance page
# - Log Analytics tables and alerts
```

Recommended evidence artifacts:
- Policy compliance export (JSON/CSV)
- Exception register with approvals and expiry dates
- Penetration test and vulnerability scan summary
- DR test report with RTO/RPO outcomes
- Sign-off record from Security and Compliance teams

### Step 7.4: Detailed Note - How to Test Controls on Azure

This note provides a structured approach to test technical and operational controls in Azure and produce audit-ready evidence.

#### Test Strategy

1. Define control scope (subscriptions, resource groups, workloads).
2. For each control, run both:
     - Positive test: verify approved behavior works.
     - Negative test: verify non-approved behavior is blocked.
3. Capture objective evidence (CLI output, portal export, alert IDs, ticket IDs).
4. Record result, owner, remediation due date, and retest date.

#### Control-by-Control Test Procedures

##### A. Policy Enforcement Controls

Objective: Confirm PBMM policy assignment blocks or audits disallowed configurations.

Test steps:
1. Trigger a compliance refresh scan.
2. Query non-compliant states by policy assignment.
3. Attempt a known disallowed deployment (for example, non-Canada region resource) in a test resource group.

Evidence to capture:
- Policy assignment details (`name`, `scope`, `enforcementMode`)
- Non-compliant resource list with policy names
- Deployment error proving deny behavior when expected

```bash
ASSIGNMENT_NAME="pbmm-compliance-assignment"
ASSIGNMENT_ID=$(az policy assignment show --name "$ASSIGNMENT_NAME" --query id -o tsv)

az policy state list \
    --policy-assignment "$ASSIGNMENT_ID" \
    --filter "complianceState eq 'NonCompliant'" \
    --top 100 \
    -o table
```

Pass criteria:
- Required policies show compliant state or approved exceptions.
- Disallowed test deployment is denied where control is `Deny`.

##### B. Identity and Access Controls (MFA, Least Privilege, PIM)

Objective: Verify privileged access is controlled, time-bound, and auditable.

Test steps:
1. Enumerate high-privilege role assignments (`Owner`, `User Access Administrator`).
2. Validate only approved groups/users have standing access.
3. Execute a PIM activation test (if enabled) and verify activation logs.
4. Validate MFA requirement for admin sign-in via Conditional Access reports.

Evidence to capture:
- Role assignment export at subscription scope
- PIM activation record (requester, approver, duration)
- Conditional Access sign-in report showing MFA enforcement

```bash
SUBSCRIPTION_ID="<subscription-id>"
az role assignment list \
    --scope "/subscriptions/$SUBSCRIPTION_ID" \
    --query "[?roleDefinitionName=='Owner' || roleDefinitionName=='User Access Administrator'].{principalName:principalName, role:roleDefinitionName}" \
    -o table
```

Pass criteria:
- Privileged access is limited and justified.
- Temporary elevation is used where required by policy.

##### C. Network Segmentation and Ingress Controls

Objective: Ensure workloads are reachable only through approved paths.

Test steps:
1. Test approved ingress endpoint (for example, Application Gateway) returns expected response.
2. Test direct backend endpoint is blocked.
3. Review NSG and app access restrictions for deny-by-default posture.
4. Validate private endpoint connectivity for internal dependencies.

Evidence to capture:
- HTTP status from approved ingress path (`200` expected)
- HTTP status from direct backend path (`403` or blocked expected)
- Access restriction and NSG rule exports

Pass criteria:
- Public access is constrained to approved ingress path only.
- Direct backend exposure is not available.

##### D. Data Residency and Geographic Controls

Objective: Confirm in-scope resources stay in Canada regions.

Test steps:
1. List all resources and filter for non-Canada locations.
2. Investigate and remediate any exceptions.

Evidence to capture:
- Resource inventory query output
- Approved exception records if any non-Canada service dependency exists

```bash
az resource list \
    --query "[?location!=null && !starts_with(to_string(location),'canada')].{name:name,type:type,location:location,resourceGroup:resourceGroup}" \
    -o table
```

Pass criteria:
- No unexpected non-Canada resources.

##### E. Encryption Controls (At Rest and In Transit)

Objective: Verify encryption settings match PBMM baseline.

Test steps:
1. Confirm HTTPS-only and minimum TLS settings on storage/web endpoints.
2. Confirm Key Vault soft-delete and purge protection are enabled.
3. Where CMK is required, verify key URI assignment and access permissions.

Evidence to capture:
- Storage and Key Vault configuration exports
- Key rotation/expiry policy evidence
- Certificate inventory for public endpoints

Pass criteria:
- All critical services enforce encryption requirements.

##### F. Logging, Monitoring, and Alerting Controls

Objective: Ensure security-relevant events are collected, retained, and alerted.

Test steps:
1. Verify Log Analytics workspace location and retention.
2. Confirm diagnostic settings are enabled for in-scope resources.
3. Trigger a controlled test event and verify alert/action group notification.

Evidence to capture:
- Workspace configuration output
- Diagnostic settings export
- Alert instance ID and notification proof

Pass criteria:
- Logs are collected for required resource types.
- Alerts trigger within expected SLA.

##### G. Backup and Recovery Controls

Objective: Validate restore capability and recovery objectives.

Test steps:
1. Confirm backups are enabled for in-scope data stores.
2. Execute test restore in isolated environment.
3. Measure and record achieved RTO and RPO.

Evidence to capture:
- Backup policy configuration
- Restore job status and timestamps
- RTO/RPO comparison report

Pass criteria:
- Restore succeeds and meets documented RTO/RPO targets.

#### Test Cadence Recommendation

- Daily: automated policy/compliance checks for critical subscriptions.
- Weekly: review high-severity security alerts and open remediation items.
- Monthly: full control validation sample across all control families.
- Quarterly: penetration testing or independent security assessment.
- After major change: rerun affected control tests before production cutover.

#### Required Test Record Template

For each control test, document:
1. Control ID and control objective
2. Test date, tester, and environment
3. Test steps executed
4. Result (`Pass`, `Fail`, `Pass with Exception`)
5. Evidence file names/links
6. Defect/remediation ticket ID
7. Retest date and closure status

---

## Phase 8: Documentation & Authorization (Week 10-12)

### Step 8.1: Create System Security Plan (SSP)

Required sections:
1. System Identification
2. System Categorization
3. System Architecture
4. Security Control Implementation
5. Interconnection Security Agreements
6. Continuous Monitoring Strategy
7. Plan of Action and Milestones (POA&M)

### Step 8.2: Obtain Authority to Operate (ATO)

1. Submit security package to Authorizing Official
2. Address any findings
3. Receive ATO letter
4. Implement continuous monitoring

---

## Success Criteria Checklist

- [ ] All custom policies deployed successfully
- [ ] 95%+ overall compliance score
- [ ] All resources in Canadian regions
- [ ] MFA enabled for all admin accounts
- [ ] Logging enabled with 365-day retention
- [ ] Backups configured and tested
- [ ] Network segmentation implemented
- [ ] Encryption at rest and in transit enabled
- [ ] Security assessment completed with remediation plan
- [ ] System Security Plan (SSP) approved
- [ ] Authority to Operate (ATO) obtained

---

## Next Steps

1. Deploy first workload in PBMM environment
2. Establish change management process
3. Conduct monthly compliance reviews
4. Perform quarterly security assessments
5. Update documentation as environment evolves

**Congratulations!** You have successfully implemented a PBMM-compliant greenfield Azure environment.
