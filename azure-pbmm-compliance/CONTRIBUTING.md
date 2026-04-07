# Contributing to Azure PBMM Compliance Implementation

Thank you for your interest in contributing to this PBMM compliance implementation! This repository helps organizations achieve Canada Federal PBMM compliance in Microsoft Azure.

## Table of Contents
- [Code of Conduct](#code-of-conduct)
- [How Can I Contribute?](#how-can-i-contribute)
- [Development Setup](#development-setup)
- [Submission Guidelines](#submission-guidelines)
- [Coding Standards](#coding-standards)
- [Testing Requirements](#testing-requirements)

## Code of Conduct

This project adheres to a code of conduct that all contributors are expected to follow:
- Be respectful and inclusive
- Focus on what is best for the community
- Show empathy towards others
- Accept constructive criticism gracefully

## How Can I Contribute?

### Reporting Issues

Before creating an issue, please check if a similar issue already exists. When creating an issue, include:

- **Clear title**: Summarize the issue in the title
- **Detailed description**: Explain the problem or enhancement
- **Steps to reproduce**: For bugs, provide clear reproduction steps
- **Expected vs actual behavior**: What should happen vs what does happen
- **Environment details**: Azure region, PowerShell version, etc.
- **Screenshots**: If applicable

### Suggesting Enhancements

Enhancement suggestions are welcome! Please include:

- **Use case**: Why is this enhancement needed?
- **Proposed solution**: How should it work?
- **Alternatives considered**: What other approaches did you consider?
- **PBMM alignment**: How does this align with PBMM requirements?

### Pull Requests

1. **Fork the repository** and create your branch from `main`
2. **Make your changes** following our coding standards
3. **Test thoroughly** in a non-production environment
4. **Update documentation** if you've changed functionality
5. **Submit a pull request** with a clear description

## Development Setup

### Prerequisites

```bash
# PowerShell 7 or later
pwsh --version

# Azure PowerShell modules
Install-Module -Name Az -AllowClobber -Force

# Azure CLI (alternative to PowerShell)
az --version

# Git
git --version
```

### Local Setup

```bash
# Clone the repository
git clone https://github.com/yourusername/azure-pbmm-compliance.git
cd azure-pbmm-compliance

# Create a feature branch
git checkout -b feature/your-feature-name

# Make your changes
# ...

# Test your changes
# See Testing Requirements section
```

## Submission Guidelines

### Branch Naming Convention

- `feature/` - New features or enhancements
- `fix/` - Bug fixes
- `docs/` - Documentation updates
- `policy/` - New or updated policy definitions
- `refactor/` - Code refactoring without functionality changes

Examples:
- `feature/add-new-control-sc-15`
- `fix/storage-encryption-policy`
- `docs/update-greenfield-guide`
- `policy/enhance-network-security`

### Commit Messages

Follow the conventional commits specification:

```
<type>(<scope>): <subject>

<body>

<footer>
```

Types:
- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Formatting, missing semicolons, etc.
- `refactor`: Code restructuring
- `test`: Adding tests
- `chore`: Maintenance tasks

Examples:
```
feat(policy): add SC-15 collaborative computing control

Add custom policy definition for collaborative computing
devices control as required by PBMM SC-15.

Closes #123
```

```
fix(deployment): correct TLS version parameter

Storage account deployment was using TLS1_0 instead of
TLS1_2. Updated to meet PBMM requirements.

Fixes #456
```

### Pull Request Template

When creating a pull request, include:

```markdown
## Description
Brief description of changes

## Type of Change
- [ ] Bug fix
- [ ] New feature
- [ ] Documentation update
- [ ] Policy enhancement
- [ ] Breaking change

## PBMM Impact
- [ ] Affects compliance controls: [List controls]
- [ ] Requires documentation update
- [ ] Changes deployment procedures

## Testing
- [ ] Tested in non-production environment
- [ ] Policy compliance validated
- [ ] No breaking changes to existing deployments
- [ ] Documentation updated

## Checklist
- [ ] Code follows style guidelines
- [ ] Self-review completed
- [ ] Comments added for complex logic
- [ ] Documentation updated
- [ ] No sensitive data in commits
```

## Coding Standards

### PowerShell

```powershell
# Use approved verbs
Get-AzResource  # ✓ Good
Fetch-AzResource  # ✗ Bad

# Use full parameter names for clarity
New-AzResourceGroup -Name "rg-test" -Location "canadacentral"  # ✓ Good
New-AzResourceGroup -n "rg-test" -l "canadacentral"  # ✗ Bad (in scripts)

# Always include error handling
try {
    $result = Get-AzResource -Name "resource1"
}
catch {
    Write-Error "Failed to get resource: $_"
}

# Use proper formatting
$config = @{
    Name     = "test"
    Location = "canadacentral"
    Tags     = @{
        Environment = "Production"
        Compliance  = "PBMM"
    }
}

# Include comments for PBMM controls
# PBMM Control SC-8: Encryption in Transit
Set-AzStorageAccount -MinimumTlsVersion TLS1_2
```

### Bash/Azure CLI

```bash
#!/bin/bash
# Use bash strict mode
set -euo pipefail

# Include PBMM control references
# PBMM Control AC-4: Network Segmentation
az network nsg create --name "nsg-prod" --resource-group "rg-prod"

# Use meaningful variable names
RESOURCE_GROUP="rg-pbmm-prod"
LOCATION="canadacentral"

# Include error handling
if ! az group create --name "$RESOURCE_GROUP" --location "$LOCATION"; then
    echo "Error: Failed to create resource group"
    exit 1
fi
```

### JSON (Policy Definitions)

```json
{
  "properties": {
    "displayName": "Clear, descriptive name",
    "description": "Detailed description including PBMM control reference",
    "metadata": {
      "version": "1.0.0",
      "category": "Appropriate category",
      "pbmmControl": "SC-8, SC-13"
    },
    "policyRule": {
      // Well-structured and commented policy logic
    }
  }
}
```

## Testing Requirements

### Pre-Submission Testing

All contributions must be tested before submission:

1. **Syntax Validation**
```powershell
# PowerShell scripts
Test-ScriptFileInfo -Path .\Deploy-PBMMPolicies.ps1

# JSON files
Get-Content .\custom-policies\*.json | Test-Json
```

2. **Deployment Testing**
```powershell
# Test in non-production subscription
.\Deploy-PBMMPolicies.ps1 `
    -TargetScope Subscription `
    -TargetId "test-subscription-id" `
    -LogAnalyticsWorkspaceId "workspace-id" `
    -WhatIf  # Dry run first
```

3. **Compliance Validation**
```powershell
# Verify policy compliance
Start-AzPolicyComplianceScan
Get-AzPolicyState | Group-Object ComplianceState
```

4. **Documentation Testing**
- Verify all markdown links work
- Test all code examples
- Ensure screenshots are current

### Test Environment Requirements

- Non-production Azure subscription
- Canada Central or Canada East region
- Appropriate permissions (Owner or Policy Contributor)
- Log Analytics workspace for testing

## Policy Contribution Guidelines

When contributing new policy definitions:

1. **Map to PBMM controls**: Clearly indicate which ITSG-33 controls the policy addresses
2. **Include metadata**: Version, category, control references
3. **Provide examples**: Include example violations and compliant configurations
4. **Document parameters**: Explain all configurable parameters
5. **Test thoroughly**: Validate in both audit and deny modes

### Policy Template

```json
{
  "properties": {
    "displayName": "PBMM - [Control Family] - [Brief Description]",
    "policyType": "Custom",
    "mode": "All",
    "description": "Detailed description. Addresses PBMM control [XX-##].",
    "metadata": {
      "version": "1.0.0",
      "category": "[Category]",
      "pbmmControl": "XX-##"
    },
    "parameters": {
      "effect": {
        "type": "String",
        "defaultValue": "Audit",
        "allowedValues": ["Audit", "Deny", "Disabled"],
        "metadata": {
          "displayName": "Effect",
          "description": "Enable or disable the execution of the policy"
        }
      }
    },
    "policyRule": {
      "if": {
        // Condition logic
      },
      "then": {
        "effect": "[parameters('effect')]"
      }
    }
  }
}
```

## Documentation Standards

- Use clear, professional language
- Include practical examples
- Reference official PBMM documentation
- Update table of contents when adding sections
- Keep line length to 120 characters max
- Use proper markdown formatting

## Security Considerations

⚠️ **NEVER commit:**
- Subscription IDs
- Tenant IDs
- Resource IDs
- API keys or secrets
- Personal information
- Actual compliance reports
- Organization-specific configurations

✓ **DO include:**
- Placeholder values (e.g., "YOUR_SUBSCRIPTION_ID")
- Template configurations
- Generic examples
- Public documentation references

## Questions?

If you have questions about contributing:

1. Check existing documentation
2. Search closed issues
3. Open a new discussion
4. Reach out to maintainers

## Recognition

Contributors will be recognized in:
- Repository README
- Release notes
- Documentation credits

Thank you for helping improve PBMM compliance for the Azure community!

---

**Note**: This is a living document. Contribution guidelines may evolve as the project grows.
