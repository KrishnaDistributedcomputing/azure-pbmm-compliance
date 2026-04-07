# 🇨🇦 Canada Federal PBMM Regulatory Compliance for Azure

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![PBMM](https://img.shields.io/badge/Compliance-PBMM-green.svg)](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)
[![Azure](https://img.shields.io/badge/Azure-Canada%20Regions-blue.svg)](https://azure.microsoft.com/en-ca/explore/global-infrastructure/geographies/#geographies)
[![Validation](https://github.com/yourusername/azure-pbmm-compliance/actions/workflows/validate.yml/badge.svg)](https://github.com/yourusername/azure-pbmm-compliance/actions/workflows/validate.yml)

A comprehensive, production-ready implementation for achieving **Canada Federal PBMM** (Protected B, Medium Integrity, Medium Availability) regulatory compliance in Microsoft Azure.

## 🎯 What is This?

This repository provides everything you need to implement PBMM compliance in Azure, including:

✅ **Custom Azure Policy definitions** tailored for PBMM requirements  
✅ **Policy initiative** bundling 185+ security controls  
✅ **Automated deployment scripts** (PowerShell & Bash)  
✅ **Complete documentation** for both new and existing environments  
✅ **Compliance mapping** to ITSG-33 security controls  
✅ **Step-by-step guides** for greenfield and brownfield deployments

---

## 🚀 Quick Start

### New to PBMM?
1. **Start here**: [PBMM-EXPLAINED.md](PBMM-EXPLAINED.md) - Comprehensive guide explaining what PBMM is and why it matters
2. **Then**: [QUICKSTART.md](QUICKSTART.md) - 30-minute deployment guide

### Ready to Deploy?

**New Azure Environment (Greenfield)**
```bash
# Clone this repository
git clone https://github.com/yourusername/azure-pbmm-compliance.git
cd azure-pbmm-compliance

# Follow the greenfield guide
# See: GREENFIELD-DEPLOYMENT.md
```

**Existing Azure Environment (Brownfield)**
```bash
# Clone this repository
git clone https://github.com/yourusername/azure-pbmm-compliance.git
cd azure-pbmm-compliance

# Follow the brownfield guide
# See: BROWNFIELD-DEPLOYMENT.md
```

---

## 📁 Repository Structure

```
azure-pbmm-compliance/
├── 📄 README.md                          # This file
├── 📘 PBMM-EXPLAINED.md                  # Comprehensive PBMM guide
├── 🚀 QUICKSTART.md                      # 30-minute deployment guide
├── 🆕 GREENFIELD-DEPLOYMENT.md           # New environment guide (8-12 weeks)
├── 🔄 BROWNFIELD-DEPLOYMENT.md           # Existing environment guide (12-20 weeks)
├── 📋 COMPLIANCE-MAPPING.md              # Policy to PBMM control mapping
├── 🤝 CONTRIBUTING.md                    # Contribution guidelines
├── 📜 LICENSE                            # MIT License
│
├── 📁 custom-policies/                   # Custom policy definitions
│   ├── network-segmentation-policy.json      # AC-4, SC-7
│   ├── data-residency-policy.json            # SA-9
│   ├── encryption-in-transit-policy.json     # SC-8
│   ├── keyvault-security-policy.json         # SC-12, SC-13, SC-28
│   └── backup-requirement-policy.json        # CP-9
│
├── 🔧 Deploy-PBMMPolicies.ps1           # PowerShell deployment script
├── 🔧 deploy-pbmm-policies.sh           # Bash deployment script
├── 🔧 Init-Repository.ps1               # PowerShell repo init script
├── 🔧 init-repository.sh                # Bash repo init script
│
├── ⚙️ pbmm-policy-initiative.json       # Main policy initiative
├── ⚙️ parameters.template.json          # Parameter template
│
└── 📁 .github/
    ├── workflows/
    │   └── validate.yml                      # CI/CD validation
    └── markdown-link-check-config.json

```

---

## 📚 Documentation Guide

### Understanding PBMM
| Document | Description | Audience |
|----------|-------------|----------|
| [PBMM-EXPLAINED.md](PBMM-EXPLAINED.md) | Complete guide to PBMM: what it is, who needs it, legal requirements | Everyone |
| [COMPLIANCE-MAPPING.md](COMPLIANCE-MAPPING.md) | Detailed mapping of policies to ITSG-33 controls | Compliance teams, auditors |

### Deployment Guides
| Document | Timeline | Complexity | Use Case |
|----------|----------|------------|----------|
| [QUICKSTART.md](QUICKSTART.md) | 30 minutes | Low | Quick overview and basic deployment |
| [GREENFIELD-DEPLOYMENT.md](GREENFIELD-DEPLOYMENT.md) | 8-12 weeks | Medium | New Azure environment, no existing resources |
| [BROWNFIELD-DEPLOYMENT.md](BROWNFIELD-DEPLOYMENT.md) | 12-20 weeks | High | Existing Azure resources, live production workloads |

### Additional Resources
| Document | Purpose |
|----------|---------|
| [CONTRIBUTING.md](CONTRIBUTING.md) | Guidelines for contributing to this repository |
| [LICENSE](LICENSE) | MIT License and disclaimer |

---

## Overview

The Canada Federal PBMM security control profile is designed for cloud-based IT services that process Protected B information with medium integrity and medium availability requirements. This implementation provides:

- **Custom Policy Definitions**: Tailored policies for PBMM-specific requirements
- **Policy Initiative**: Bundled set of policies covering key PBMM controls
- **Automated Deployment**: PowerShell and Bash scripts for easy deployment
- **Compliance Mapping**: Clear mapping to PBMM security controls

## Architecture

```
pbmm-azure-compliance/
├── custom-policies/                    # Custom policy definitions
│   ├── network-segmentation-policy.json
│   ├── data-residency-policy.json
│   ├── encryption-in-transit-policy.json
│   ├── keyvault-security-policy.json
│   └── backup-requirement-policy.json
├── pbmm-policy-initiative.json        # Main policy initiative
├── Deploy-PBMMPolicies.ps1            # PowerShell deployment script
├── deploy-pbmm-policies.sh            # Bash deployment script
├── README.md                          # This file
└── COMPLIANCE-MAPPING.md              # Policy to PBMM control mapping
```

## Key Components

### Custom Policies

1. **Network Segmentation (AC-4, SC-7)**
   - Ensures all subnets have Network Security Groups attached
   - Enforces proper network segmentation and boundary protection
   - Effect: Audit or Deny

2. **Data Residency (SA-9)**
   - Restricts resource deployment to Canadian regions only
   - Ensures data sovereignty compliance
   - Effect: Deny (recommended)

3. **Encryption in Transit (SC-8)**
   - Requires TLS 1.2 or higher for storage accounts
   - Enforces encryption of data in transit
   - Effect: Audit or Deny

4. **Key Vault Security (SC-12, SC-13, SC-28)**
   - Requires purge protection and soft delete
   - Denies public network access
   - Enforces cryptographic key management best practices
   - Effect: Audit or Deny

5. **Backup Requirements (CP-9)**
   - Ensures virtual machines are protected with Azure Backup
   - Supports backup and recovery capabilities
   - Effect: AuditIfNotExists

### Built-in Policies (Included in Initiative)

- Azure Defender enablement
- Multi-factor authentication requirements
- Storage encryption at rest
- SQL auditing and threat detection
- Virtual machine disk encryption
- Diagnostic logging requirements

## Prerequisites

- Azure subscription or Management Group
- Appropriate permissions:
  - `Microsoft.Authorization/policyDefinitions/write`
  - `Microsoft.Authorization/policySetDefinitions/write`
  - `Microsoft.Authorization/policyAssignments/write`
- Log Analytics workspace (for diagnostic logging)
- Azure PowerShell modules OR Azure CLI installed

### PowerShell Requirements

```powershell
Install-Module -Name Az.Resources -Force
Install-Module -Name Az.PolicyInsights -Force
```

### Azure CLI Requirements

```bash
# Ensure Azure CLI is installed and updated
az --version
az upgrade

# Install jq for JSON processing (if not already installed)
# Ubuntu/Debian:
sudo apt-get install jq

# macOS:
brew install jq
```

## Deployment

### Option 1: PowerShell Deployment

```powershell
# Deploy to a subscription
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "12345678-1234-1234-1234-123456789012" `
    -LogAnalyticsWorkspaceId "/subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx" `
    -AssignPolicies

# Deploy to a management group
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope ManagementGroup `
    -TargetId "PBMM-MG" `
    -LogAnalyticsWorkspaceId "/subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx"
```

### Option 2: Azure CLI Deployment

```bash
# Make the script executable
chmod +x deploy-pbmm-policies.sh

# Deploy to a subscription with auto-assignment
./deploy-pbmm-policies.sh \
    -s subscription \
    -i 12345678-1234-1234-1234-123456789012 \
    -w /subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx \
    -a

# Deploy to a management group
./deploy-pbmm-policies.sh \
    -s managementgroup \
    -i PBMM-MG \
    -w /subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx
```

### Parameters

| Parameter | Description | Required |
|-----------|-------------|----------|
| TargetScope / -s | Deployment scope: `Subscription` or `ManagementGroup` | Yes |
| TargetId / -i | Subscription ID or Management Group ID | Yes |
| LogAnalyticsWorkspaceId / -w | Full resource ID of Log Analytics workspace | Yes |
| AssignPolicies / -a | Automatically assign policies after deployment | No |

## Post-Deployment Configuration

### 1. Review Deployed Policies

Navigate to Azure Portal → Policy → Definitions and verify:
- All custom policies are deployed
- The PBMM initiative is available

### 2. Assign the Initiative (if not auto-assigned)

```powershell
New-AzPolicyAssignment `
    -Name "pbmm-compliance-assignment" `
    -DisplayName "Canada Federal PBMM Compliance" `
    -Scope "/subscriptions/<subscription-id>" `
    -PolicySetDefinition "/subscriptions/<subscription-id>/providers/Microsoft.Authorization/policySetDefinitions/pbmm-regulatory-compliance" `
    -Location "canadacentral" `
    -AssignIdentity
```

### 3. Configure Managed Identity Permissions

For policies with `DeployIfNotExists` or `Modify` effects, assign RBAC roles to the managed identity:

```powershell
# Get the assignment
$assignment = Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"

# Assign Contributor role (adjust scope as needed)
New-AzRoleAssignment `
    -ObjectId $assignment.Identity.PrincipalId `
    -RoleDefinitionName "Contributor" `
    -Scope "/subscriptions/<subscription-id>"
```

### 4. Monitor Compliance

- Navigate to Azure Portal → Policy → Compliance
- Select the PBMM assignment
- Review compliance status and non-compliant resources
- Create remediation tasks for supported policies

## Customization

### Adjusting Policy Effects

Edit the parameter values during assignment:

```json
{
  "effect": {
    "value": "Audit"  // Change to "Deny" for enforcement
  },
  "retentionDays": {
    "value": 730  // Increase retention period
  }
}
```

### Excluding Resources

Use policy exclusions for resources that require exemption:

```powershell
New-AzPolicyExemption `
    -Name "dev-environment-exemption" `
    -DisplayName "Development Environment Exemption" `
    -Scope "/subscriptions/<subscription-id>/resourceGroups/dev-rg" `
    -PolicyAssignment $assignment `
    -ExemptionCategory "Waiver"
```

### Adding Custom Policies

1. Create a new policy JSON file in `custom-policies/`
2. Update the deployment scripts to include the new policy
3. Add the policy reference to the initiative definition

## Compliance Monitoring

### Generate Compliance Report

```powershell
# Get compliance summary
$compliance = Get-AzPolicyStateSummary `
    -PolicyAssignmentName "pbmm-compliance-assignment"

# Export to CSV
Get-AzPolicyState `
    -PolicyAssignmentName "pbmm-compliance-assignment" `
    -Filter "ComplianceState eq 'NonCompliant'" | 
    Export-Csv -Path "pbmm-compliance-report.csv" -NoTypeInformation
```

### Remediation

```powershell
# Create remediation task for a specific policy
$policyAssignment = Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"
$policyDefinition = Get-AzPolicyDefinition -Id "<policy-definition-id>"

Start-AzPolicyRemediation `
    -Name "remediate-storage-encryption" `
    -PolicyAssignmentId $policyAssignment.ResourceId `
    -PolicyDefinitionReferenceId "RequireStorageEncryption"
```

## PBMM Control Coverage

This implementation addresses the following PBMM security control families:

- **AC (Access Control)**: Network segmentation, identity management
- **AU (Audit and Accountability)**: Diagnostic logging, SQL auditing
- **CP (Contingency Planning)**: Backup requirements
- **IA (Identification and Authentication)**: MFA requirements
- **SA (System and Services Acquisition)**: Data residency
- **SC (System and Communications Protection)**: Encryption, network protection
- **SI (System and Information Integrity)**: Threat detection, security monitoring

For detailed control mapping, see [COMPLIANCE-MAPPING.md](COMPLIANCE-MAPPING.md)

## Troubleshooting

### Common Issues

1. **Policy assignment fails with "Insufficient permissions"**
   - Ensure you have `Microsoft.Authorization/policyAssignments/write` permission
   - Verify you're authenticated to the correct tenant

2. **Custom policies not found when creating initiative**
   - Wait a few minutes after deploying custom policies
   - Verify policies were created at the correct scope

3. **Managed identity cannot perform remediation**
   - Assign appropriate RBAC roles to the policy assignment's managed identity
   - Common roles: Contributor, Security Admin

4. **Compliance data not showing**
   - Wait 30 minutes for initial compliance scan
   - Trigger on-demand scan: `Start-AzPolicyComplianceScan`

## Security Considerations

- **Data Residency**: Policies enforce Canadian region deployment
- **Encryption**: All data must be encrypted at rest and in transit
- **Logging**: Minimum 365-day retention for audit logs
- **Network Security**: Default deny posture with NSG requirements
- **Key Management**: Hardware-backed keys recommended for PBMM workloads

## Updates and Maintenance

### Updating Policies

```powershell
# Update a policy definition
Set-AzPolicyDefinition `
    -Name "pbmm-network-segmentation" `
    -Policy (Get-Content "./custom-policies/network-segmentation-policy.json" | ConvertFrom-Json).properties.policyRule
```

### Version Control

- All policy definitions include version metadata
- Tag releases for production deployments
- Test in non-production environment first

## Support and Contributions

For issues, questions, or contributions:
- Review the PBMM security control profile documentation
- Check Azure Policy documentation
- Consult with your organization's security team

## References

- [Canada Federal PBMM Security Control Profile](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)
- [Azure Policy Documentation](https://docs.microsoft.com/azure/governance/policy/)
- [Azure Security Benchmark](https://docs.microsoft.com/security/benchmark/azure/)
- [Azure Canada Regions](https://azure.microsoft.com/global-infrastructure/geographies/#geographies)

## License

This implementation is provided as-is for organizations seeking PBMM compliance in Azure.

---

**Note**: This implementation provides a baseline for PBMM compliance. Organizations should conduct their own security assessments and customize policies based on specific requirements and risk tolerance.
