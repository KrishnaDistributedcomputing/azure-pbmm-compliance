# Canada Federal PBMM Regulatory Compliance for Azure

This repository contains Azure Policy definitions and deployment automation for enforcing Canada Federal Protected B, Medium Integrity, Medium Availability (PBMM) regulatory compliance requirements.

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
