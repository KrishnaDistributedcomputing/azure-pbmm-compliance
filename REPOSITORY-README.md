# Azure PBMM Compliance Implementation

[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)
[![Government of Canada](https://img.shields.io/badge/Government-Canada-red.svg)](https://www.canada.ca)
[![PBMM](https://img.shields.io/badge/Compliance-PBMM-green.svg)](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)

**Azure Policy implementation for Canada Federal Protected B, Medium Integrity, Medium Availability (PBMM) regulatory compliance**

---

## ⚠️ IMPORTANT DISCLAIMERS

### Official Use Notice
This repository contains reference implementations and best practices for achieving PBMM compliance in Microsoft Azure. It is provided **AS-IS** without warranty of any kind.

### Government of Canada Notice
- This is **NOT** an official Government of Canada product
- This is **NOT** endorsed by Treasury Board of Canada Secretariat
- This is **NOT** a substitute for official PBMM assessment and authorization
- Use of this implementation does **NOT** guarantee compliance or Authority to Operate (ATO)

### Legal Disclaimer
```
Copyright 2024 Krishna Distributed Computing

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

    http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
```

### Security Notice
- **DO NOT** include sensitive information in issues or pull requests
- **DO NOT** commit credentials, API keys, or classified information
- **DO NOT** use this for Protected C or higher classifications without proper authorization
- Report security vulnerabilities privately (see [SECURITY.md](SECURITY.md))

### Compliance Responsibility
Organizations implementing this solution are responsible for:
- Conducting their own security assessments
- Obtaining proper authorization (ATO) from their Authorizing Official
- Maintaining continuous compliance monitoring
- Documenting residual risks and compensating controls
- Meeting all PBMM requirements not covered by this implementation

---

## 📋 Table of Contents

- [What is PBMM?](#what-is-pbmm)
- [Features](#features)
- [Quick Start](#quick-start)
- [Documentation](#documentation)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Installation](#installation)
- [Usage](#usage)
- [Contributing](#contributing)
- [Support](#support)
- [License](#license)
- [Acknowledgments](#acknowledgments)

---

## What is PBMM?

**PBMM** (Protected B, Medium Integrity, Medium Availability) is the security control profile required for cloud-based IT services processing Government of Canada Protected B information.

Protected B information includes:
- Personal information under the Privacy Act
- Procurement and contracting data
- Financial records
- Healthcare information
- Law enforcement data

For complete details, see [PBMM-EXPLAINED.md](PBMM-EXPLAINED.md)

---

## Features

### 🛡️ Security Controls

- ✅ **Data Residency**: Enforces Canadian region deployment (Canada Central, Canada East)
- ✅ **Encryption at Rest**: Storage, VMs, databases, Key Vault
- ✅ **Encryption in Transit**: TLS 1.2+ enforcement
- ✅ **Network Segmentation**: NSG requirements, Azure Firewall integration
- ✅ **Identity & Access**: MFA requirements, Privileged Identity Management
- ✅ **Logging & Monitoring**: 365-day retention, Azure Sentinel integration
- ✅ **Backup & Recovery**: VM backup enforcement, disaster recovery
- ✅ **Key Management**: Azure Key Vault with HSM backing, purge protection

### 📦 Components

- **5 Custom Policy Definitions** for PBMM-specific requirements
- **1 Policy Initiative** bundling 13+ policies
- **PowerShell Deployment Script** for Windows environments
- **Bash Deployment Script** for Linux/Mac environments
- **Comprehensive Documentation** for greenfield and brownfield scenarios

### 🎯 PBMM Control Coverage

Addresses security control families:
- **AC** - Access Control
- **AU** - Audit and Accountability  
- **CP** - Contingency Planning
- **IA** - Identification and Authentication
- **SA** - System and Services Acquisition
- **SC** - System and Communications Protection
- **SI** - System and Information Integrity

For detailed mapping, see [COMPLIANCE-MAPPING.md](COMPLIANCE-MAPPING.md)

---

## Quick Start

### For New Azure Environments (Greenfield)

```powershell
# 1. Clone repository
git clone https://github.com/kvdistributedcomputing/azure-pbmm-compliance.git
cd azure-pbmm-compliance

# 2. Deploy policies
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "YOUR_SUBSCRIPTION_ID" `
    -LogAnalyticsWorkspaceId "YOUR_WORKSPACE_RESOURCE_ID" `
    -AssignPolicies

# 3. Verify deployment
Get-AzPolicyAssignment -Name "pbmm-compliance-assignment"
```

📖 **Full Guide**: [GREENFIELD-DEPLOYMENT.md](GREENFIELD-DEPLOYMENT.md)

### For Existing Azure Environments (Brownfield)

```bash
# 1. Run assessment
./assessment-scripts/inventory.ps1

# 2. Review gaps
./assessment-scripts/compliance-check.ps1

# 3. Deploy in audit mode first
./deploy-pbmm-policies.sh -s subscription -i YOUR_SUB_ID -w YOUR_WORKSPACE_ID
```

📖 **Full Guide**: [BROWNFIELD-DEPLOYMENT.md](BROWNFIELD-DEPLOYMENT.md)

---

## Documentation

| Document | Description | Audience |
|----------|-------------|----------|
| [PBMM-EXPLAINED.md](PBMM-EXPLAINED.md) | Comprehensive PBMM overview | All users |
| [QUICKSTART.md](QUICKSTART.md) | 30-minute deployment guide | Technical users |
| [GREENFIELD-DEPLOYMENT.md](GREENFIELD-DEPLOYMENT.md) | New environment setup (8-12 weeks) | Architects, Engineers |
| [BROWNFIELD-DEPLOYMENT.md](BROWNFIELD-DEPLOYMENT.md) | Existing environment migration (12-20 weeks) | Migration teams |
| [COMPLIANCE-MAPPING.md](COMPLIANCE-MAPPING.md) | Policy to PBMM control mapping | Compliance specialists |
| [SECURITY.md](SECURITY.md) | Security policy and vulnerability reporting | Security teams |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Contribution guidelines | Contributors |

---

## Repository Structure

```
azure-pbmm-compliance/
├── README.md                           # This file
├── LICENSE                             # Apache 2.0 license
├── DISCLAIMER.md                       # Legal disclaimers
├── SECURITY.md                         # Security policy
├── CONTRIBUTING.md                     # Contribution guidelines
├── CODE_OF_CONDUCT.md                  # Code of conduct
│
├── docs/                               # Documentation
│   ├── PBMM-EXPLAINED.md              # PBMM overview
│   ├── QUICKSTART.md                  # Quick start guide
│   ├── GREENFIELD-DEPLOYMENT.md       # Greenfield guide
│   ├── BROWNFIELD-DEPLOYMENT.md       # Brownfield guide
│   └── COMPLIANCE-MAPPING.md          # Control mapping
│
├── policies/                           # Policy definitions
│   ├── initiative/
│   │   └── pbmm-policy-initiative.json
│   └── custom/
│       ├── network-segmentation-policy.json
│       ├── data-residency-policy.json
│       ├── encryption-in-transit-policy.json
│       ├── keyvault-security-policy.json
│       └── backup-requirement-policy.json
│
├── scripts/                            # Deployment scripts
│   ├── Deploy-PBMMPolicies.ps1        # PowerShell deployment
│   └── deploy-pbmm-policies.sh        # Bash deployment
│
├── templates/                          # Templates
│   └── parameters.template.json       # Parameter template
│
└── examples/                           # Example configurations
    └── sample-deployment.json
```

---

## Prerequisites

### Required Permissions

- **Owner** or **Policy Contributor** role on target subscription/management group
- **Azure AD Global Administrator** (for MFA and PIM configuration)

### Required Tools

**Option 1: PowerShell**
- PowerShell 7.0+
- Az.Resources module 6.0+
- Az.PolicyInsights module 1.6+

**Option 2: Azure CLI**
- Azure CLI 2.50+
- jq (JSON processor)

### Required Azure Resources

- Log Analytics workspace in Canada Central or Canada East
- Azure AD Premium P2 (for Conditional Access and PIM)
- Appropriate budget (see cost estimates in documentation)

---

## Installation

### 1. Clone Repository

```bash
git clone https://github.com/kvdistributedcomputing/azure-pbmm-compliance.git
cd azure-pbmm-compliance
```

### 2. Install PowerShell Modules (if using PowerShell)

```powershell
Install-Module -Name Az.Resources -MinimumVersion 6.0 -Force
Install-Module -Name Az.PolicyInsights -MinimumVersion 1.6 -Force
Install-Module -Name Az.Accounts -Force
```

### 3. Verify Azure CLI (if using Bash)

```bash
az --version
# Ensure version 2.50 or higher

# Install jq if not present
# Ubuntu/Debian: sudo apt-get install jq
# macOS: brew install jq
```

---

## Usage

### Basic Deployment

```powershell
# PowerShell - Subscription scope
.\scripts\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "12345678-1234-1234-1234-123456789012" `
    -LogAnalyticsWorkspaceId "/subscriptions/.../workspaces/..." `
    -AssignPolicies
```

```bash
# Bash - Management group scope
./scripts/deploy-pbmm-policies.sh \
    -s managementgroup \
    -i "PBMM-Production" \
    -w "/subscriptions/.../workspaces/..." \
    -a
```

### Advanced Configuration

See [parameters.template.json](templates/parameters.template.json) for customization options.

### Monitoring Compliance

```powershell
# Get compliance summary
Get-AzPolicyStateSummary -PolicyAssignmentName "pbmm-compliance-assignment"

# Export non-compliant resources
Get-AzPolicyState -Filter "ComplianceState eq 'NonCompliant'" | 
    Export-Csv -Path "compliance-report.csv"
```

---

## Contributing

We welcome contributions from the community! Please read [CONTRIBUTING.md](CONTRIBUTING.md) for:
- How to submit issues
- Pull request process
- Coding standards
- Testing requirements

### Areas for Contribution

- 🐛 Bug fixes and issue resolution
- 📖 Documentation improvements
- 🔧 Additional policy definitions
- 🧪 Test coverage expansion
- 🌐 Translations (French/English)

---

## Support

### Community Support

- **Issues**: [GitHub Issues](https://github.com/kvdistributedcomputing/azure-pbmm-compliance/issues)
- **Discussions**: [GitHub Discussions](https://github.com/kvdistributedcomputing/azure-pbmm-compliance/discussions)

### Official Resources

- [ITSG-33 Security Controls](https://cyber.gc.ca/en/guidance/it-security-risk-management-lifecycle-approach-itsg-33)
- [PBMM Cloud Profile](https://www.canada.ca/en/government/system/digital-government/digital-government-innovations/cloud-services/government-canada-security-control-profile-cloud-based-it-services.html)
- [Azure Canada Compliance](https://docs.microsoft.com/azure/compliance/offerings/offering-canada-federal-pbmm)

### Commercial Support

For professional services, security assessments, or implementation assistance, contact:
- Krishna Distributed Computing: [Contact Information]

---

## License

This project is licensed under the Apache License 2.0 - see the [LICENSE](LICENSE) file for details.

### Third-Party Licenses

This project includes policies that reference Microsoft Azure built-in policy definitions, which are provided under Microsoft's terms of service.

---

## Acknowledgments

- **Government of Canada**: For publishing the PBMM security control profile
- **Microsoft Azure**: For providing PBMM-compliant cloud infrastructure
- **Canadian Centre for Cyber Security**: For ITSG-33 guidance
- **Community Contributors**: See [CONTRIBUTORS.md](CONTRIBUTORS.md)

---

## Disclaimer

**This implementation provides technical controls to support PBMM compliance. Organizations are responsible for:**

- ✓ Conducting security assessments
- ✓ Obtaining Authority to Operate (ATO)
- ✓ Implementing administrative controls
- ✓ Maintaining operational controls
- ✓ Documenting all compliance activities
- ✓ Continuous monitoring and assessment

**The authors and contributors are not responsible for:**

- ✗ Compliance failures or breaches
- ✗ Unauthorized access or data loss
- ✗ Regulatory penalties or sanctions
- ✗ Damages arising from use of this implementation

---

## Version History

- **v1.0.0** (2024) - Initial release
  - 5 custom policies
  - 1 policy initiative
  - PowerShell and Bash deployment scripts
  - Comprehensive documentation

---

<p align="center">
  <strong>Built with 🍁 for Canada</strong><br>
  <sub>Ensuring secure cloud computing for Government of Canada</sub>
</p>

<p align="center">
  <a href="#top">Back to Top ↑</a>
</p>
