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
