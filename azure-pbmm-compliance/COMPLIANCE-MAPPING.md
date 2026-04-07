# PBMM Compliance Mapping

This document provides detailed mapping between Azure Policy definitions in this implementation and Canada Federal PBMM security controls.

## Control Families Overview

| Family | Name | Policies Count |
|--------|------|----------------|
| AC | Access Control | 3 |
| AU | Audit and Accountability | 2 |
| CP | Contingency Planning | 1 |
| IA | Identification and Authentication | 2 |
| SA | System and Services Acquisition | 1 |
| SC | System and Communications Protection | 7 |
| SI | System and Information Integrity | 2 |

---

## Detailed Control Mapping

### AC - Access Control

#### AC-4: Information Flow Enforcement

**PBMM Requirement**: The information system enforces approved authorizations for controlling the flow of information within the system and between interconnected systems.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Network Segmentation | Custom | Audit/Deny | Requires NSGs on all subnets to control traffic flow |

**Validation**:
```bash
# Check NSG assignment on subnets
az network vnet subnet list --resource-group <rg> --vnet-name <vnet> \
  --query "[].{Name:name, NSG:networkSecurityGroup.id}"
```

---

#### AC-17: Remote Access

**PBMM Requirement**: The organization establishes and documents usage restrictions, configuration/connection requirements, and implementation guidance for each type of remote access allowed.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Block Public Network Access | Built-in | Audit/Deny | Prevents public internet access to PaaS resources |
| Key Vault Security | Custom | Audit/Deny | Requires private endpoints for Key Vault |

**Validation**:
```powershell
# Check public network access settings
Get-AzResource -ResourceType "Microsoft.Storage/storageAccounts" | 
  Select-Object Name, @{Name="PublicAccess";Expression={
    (Get-AzStorageAccount -ResourceGroupName $_.ResourceGroupName -Name $_.Name).AllowBlobPublicAccess
  }}
```

---

#### AC-20: Use of External Information Systems

**PBMM Requirement**: The organization establishes terms and conditions for authorized individuals to access the information system from external information systems.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Data Residency | Custom | Deny | Prevents deployment outside Canadian regions |

---

### AU - Audit and Accountability

#### AU-2: Audit Events

**PBMM Requirement**: The information system is capable of auditing specific events and coordinates the security audit function with other organizational entities.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| SQL Auditing | Built-in | AuditIfNotExists | Requires SQL Server auditing enabled |
| Require Diagnostic Logs | Built-in | DeployIfNotExists | Deploys diagnostic settings to Log Analytics |

**Validation**:
```bash
# Check diagnostic settings
az monitor diagnostic-settings list --resource <resource-id>
```

---

#### AU-11: Audit Record Retention

**PBMM Requirement**: The organization retains audit records for 365 days minimum to provide support for after-the-fact investigations.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| SQL Auditing | Built-in | AuditIfNotExists | Enforces 365-day retention parameter |

**Configuration**:
```json
{
  "retentionDays": {
    "value": 365
  }
}
```

---

### CP - Contingency Planning

#### CP-9: Information System Backup

**PBMM Requirement**: The organization conducts backups of user-level information, system-level information, and information system documentation.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| VM Backup Requirement | Custom | AuditIfNotExists | Ensures VMs are protected with Azure Backup |

**Validation**:
```powershell
# Check backup configuration
Get-AzRecoveryServicesBackupItem `
  -BackupManagementType AzureVM `
  -WorkloadType AzureVM `
  -VaultId <vault-id>
```

**Exemption Pattern**:
- Tag VMs with `BackupExempt: true` for development/test resources
- Document exemption rationale in Azure Policy

---

### IA - Identification and Authentication

#### IA-2(1): Network Access to Privileged Accounts - Multi-Factor Authentication

**PBMM Requirement**: The information system implements multi-factor authentication for network access to privileged accounts.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| MFA for Owner Accounts | Built-in | AuditIfNotExists | Requires MFA for subscription owners |
| MFA for Write Access | Built-in | AuditIfNotExists | Requires MFA for accounts with write permissions |

**Validation**:
```bash
# Check MFA status for users
az ad user list --query "[].{UPN:userPrincipalName, MFA:strongAuthenticationMethods}"
```

---

#### IA-5(1): Password-Based Authentication - Password Complexity

**PBMM Requirement**: The information system enforces password complexity requirements.

**Implementation**:
- Enforced through Azure AD configuration (not policy-based)
- Requires manual verification in Azure AD Identity Protection

**Configuration Checklist**:
- [ ] Password complexity enabled in Azure AD
- [ ] Minimum 14 characters
- [ ] Complexity requirements enabled
- [ ] Password history: 24 passwords
- [ ] Maximum password age: 90 days

---

### SA - System and Services Acquisition

#### SA-9: External Information System Services

**PBMM Requirement**: The organization requires providers of external information system services to comply with organizational information security requirements.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Data Residency | Custom | Deny | Restricts resources to Canadian regions only |

**Allowed Locations**:
- Canada Central (Primary)
- Canada East (Secondary)

**Validation**:
```bash
# Verify all resources are in Canada
az resource list --query "[?location!='canadacentral' && location!='canadaeast'].{Name:name, Location:location, Type:type}"
```

---

### SC - System and Communications Protection

#### SC-7: Boundary Protection

**PBMM Requirement**: The information system monitors and controls communications at the external boundary and at key internal boundaries.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Network Segmentation | Custom | Audit/Deny | Requires NSGs on all subnets |
| Azure Defender | Built-in | AuditIfNotExists | Enables threat detection at network boundary |

**NSG Best Practices**:
- Deny all inbound by default
- Allow specific required ports only
- Document all allow rules
- Regular NSG flow log review

---

#### SC-8: Transmission Confidentiality and Integrity

**PBMM Requirement**: The information system protects the confidentiality and integrity of transmitted information.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Encryption in Transit | Custom | Audit/Deny | Requires TLS 1.2+ for storage accounts |
| HTTPS Only | Built-in | Audit/Deny | Requires HTTPS for web apps |

**Validation**:
```powershell
# Check TLS version for storage accounts
Get-AzStorageAccount | Select-Object StorageAccountName, 
  @{Name="MinTLS";Expression={$_.MinimumTlsVersion}}
```

---

#### SC-12: Cryptographic Key Establishment and Management

**PBMM Requirement**: The organization establishes and manages cryptographic keys for required cryptography employed within the information system.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Key Vault Security | Custom | Audit/Deny | Requires purge protection, soft delete, private endpoints |

**Key Vault Requirements**:
- Purge protection: Enabled
- Soft delete: Enabled (90-day retention)
- Network access: Private endpoints only
- RBAC: Azure RBAC for data plane

**Validation**:
```bash
# Check Key Vault configuration
az keyvault show --name <vault-name> --query "{PurgeProtection:properties.enablePurgeProtection, SoftDelete:properties.enableSoftDelete, NetworkAcls:properties.networkAcls.defaultAction}"
```

---

#### SC-13: Cryptographic Protection

**PBMM Requirement**: The information system implements required cryptographic mechanisms.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Storage Encryption | Built-in | Audit | Requires encryption at rest for storage |
| VM Disk Encryption | Built-in | AuditIfNotExists | Requires Azure Disk Encryption for VMs |

**Encryption Standards**:
- Storage: AES-256
- VMs: BitLocker (Windows), dm-crypt (Linux)
- SQL: TDE (Transparent Data Encryption)
- Key management: Azure Key Vault with HSM backing

---

#### SC-28: Protection of Information at Rest

**PBMM Requirement**: The information system protects the confidentiality and integrity of information at rest.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Storage Encryption | Built-in | Audit | Enforces encryption for storage accounts |
| VM Disk Encryption | Built-in | AuditIfNotExists | Enforces disk encryption for VMs |
| SQL TDE | Built-in | AuditIfNotExists | Enforces Transparent Data Encryption |
| Key Vault Security | Custom | Audit/Deny | Ensures proper key management |

---

### SI - System and Information Integrity

#### SI-4: Information System Monitoring

**PBMM Requirement**: The organization monitors the information system to detect attacks and unauthorized system access.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Azure Defender | Built-in | AuditIfNotExists | Enables Microsoft Defender for Cloud |
| Diagnostic Logs | Built-in | DeployIfNotExists | Forwards logs to Log Analytics |

**Monitoring Components**:
- Microsoft Defender for Cloud
- Azure Sentinel (recommended)
- Log Analytics workspace
- Network Watcher flow logs

**Validation**:
```powershell
# Check Defender enablement
Get-AzSecurityPricing
```

---

#### SI-12: Information Handling and Retention

**PBMM Requirement**: The organization handles and retains information within the information system in accordance with applicable laws and policies.

**Implementation**:

| Policy | Type | Effect | Description |
|--------|------|--------|-------------|
| Data Residency | Custom | Deny | Ensures data remains in Canada |
| Audit Retention | Built-in | AuditIfNotExists | Enforces 365-day minimum retention |

---

## Compliance Validation Checklist

### Pre-Deployment

- [ ] Log Analytics workspace created in Canada Central or Canada East
- [ ] Azure Defender enabled on subscription
- [ ] Recovery Services vault configured for backups
- [ ] Azure AD MFA configuration reviewed
- [ ] Network architecture documented

### Post-Deployment

- [ ] All custom policies deployed successfully
- [ ] Policy initiative assigned to target scope
- [ ] Initial compliance scan completed (wait 30 minutes)
- [ ] Managed identity permissions configured
- [ ] Non-compliant resources identified and documented
- [ ] Remediation plan created for non-compliant resources

### Ongoing

- [ ] Weekly compliance review
- [ ] Monthly policy effectiveness review
- [ ] Quarterly security control validation
- [ ] Annual PBMM assessment
- [ ] Continuous policy updates as Azure capabilities evolve

## Policy Effectiveness Metrics

| Metric | Target | Measurement |
|--------|--------|-------------|
| Overall Compliance | > 95% | Azure Policy Compliance Dashboard |
| Data Residency Violations | 0 | Deny policy blocks violations |
| Unprotected Subnets | 0 | NSG policy audits |
| Unencrypted Storage | 0 | Encryption policy audits |
| VMs without Backup | < 5% | Backup policy (with documented exemptions) |
| MFA Coverage | 100% privileged accounts | Azure AD reporting |

## Remediation Priority Matrix

| Priority | Control | Timeline | Impact |
|----------|---------|----------|--------|
| P1 | Data Residency (SA-9) | Immediate | Critical - Regulatory violation |
| P1 | Encryption at Rest (SC-28) | 24 hours | Critical - Data exposure risk |
| P2 | Network Segmentation (AC-4) | 7 days | High - Lateral movement risk |
| P2 | MFA (IA-2) | 14 days | High - Account compromise risk |
| P3 | Backup Coverage (CP-9) | 30 days | Medium - Recovery risk |
| P4 | Audit Logging (AU-2) | 30 days | Medium - Visibility gap |

## Additional Resources

### PBMM Documentation
- [ITSG-33 Security Controls](https://cyber.gc.ca/en/guidance/annex-3a-security-control-catalogue-itsg-33)
- [Cloud Security: Medium Profile](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)

### Azure Compliance
- [Azure Canada Compliance](https://docs.microsoft.com/azure/compliance/offerings/offering-canada-federal-pbmm)
- [Azure Security Benchmark](https://docs.microsoft.com/security/benchmark/azure/introduction)

### Implementation Guides
- [Azure Landing Zones for Canada](https://docs.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/)
- [Azure Policy Samples](https://github.com/Azure/azure-policy)

---

**Last Updated**: 2024
**Version**: 1.0.0
**Maintained By**: Cloud Governance Team
