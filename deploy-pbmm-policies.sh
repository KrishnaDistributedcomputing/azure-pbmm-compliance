#!/bin/bash

#################################################################
# Canada Federal PBMM Regulatory Compliance Policy Deployment
# 
# This script deploys custom policy definitions and the PBMM
# initiative to an Azure subscription or management group.
#################################################################

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to print section headers
print_header() {
    echo ""
    print_message "$CYAN" "============================================"
    print_message "$CYAN" "$1"
    print_message "$CYAN" "============================================"
    echo ""
}

# Function to print subsection headers
print_subsection() {
    echo ""
    print_message "$CYAN" "$1"
    print_message "$CYAN" "--------------------------------------"
}

# Parse command line arguments
usage() {
    echo "Usage: $0 -s <scope> -i <id> -w <workspace-id> [-a]"
    echo "  -s: Target scope (subscription or managementgroup)"
    echo "  -i: Subscription ID or Management Group ID"
    echo "  -w: Log Analytics Workspace ID (full resource ID)"
    echo "  -a: Automatically assign policies after deployment (optional)"
    echo ""
    echo "Example:"
    echo "  $0 -s subscription -i 12345678-1234-1234-1234-123456789012 -w /subscriptions/xxx/resourceGroups/xxx/providers/Microsoft.OperationalInsights/workspaces/xxx"
    exit 1
}

AUTO_ASSIGN=false

while getopts "s:i:w:a" opt; do
    case $opt in
        s) TARGET_SCOPE=$OPTARG ;;
        i) TARGET_ID=$OPTARG ;;
        w) LOG_ANALYTICS_WORKSPACE_ID=$OPTARG ;;
        a) AUTO_ASSIGN=true ;;
        *) usage ;;
    esac
done

# Validate required parameters
if [ -z "$TARGET_SCOPE" ] || [ -z "$TARGET_ID" ] || [ -z "$LOG_ANALYTICS_WORKSPACE_ID" ]; then
    usage
fi

# Validate target scope
if [ "$TARGET_SCOPE" != "subscription" ] && [ "$TARGET_SCOPE" != "managementgroup" ]; then
    print_message "$RED" "Error: Target scope must be 'subscription' or 'managementgroup'"
    exit 1
fi

print_header "PBMM Policy Deployment Script"

# Check if logged in to Azure
print_message "$YELLOW" "Checking Azure CLI authentication..."
if ! az account show &> /dev/null; then
    print_message "$YELLOW" "Not logged in. Initiating login..."
    az login
else
    print_message "$GREEN" "Already authenticated to Azure"
fi

# Set the appropriate scope
if [ "$TARGET_SCOPE" == "subscription" ]; then
    SCOPE="/subscriptions/$TARGET_ID"
    az account set --subscription "$TARGET_ID"
    print_message "$GREEN" "Target Scope: Subscription ($TARGET_ID)"
else
    SCOPE="/providers/Microsoft.Management/managementGroups/$TARGET_ID"
    print_message "$GREEN" "Target Scope: Management Group ($TARGET_ID)"
fi

# Deploy custom policy definitions
print_subsection "Deploying Custom Policy Definitions"

CUSTOM_POLICIES=(
    "pbmm-network-segmentation:./custom-policies/network-segmentation-policy.json"
    "pbmm-data-residency:./custom-policies/data-residency-policy.json"
    "pbmm-encryption-in-transit:./custom-policies/encryption-in-transit-policy.json"
    "pbmm-keyvault-security:./custom-policies/keyvault-security-policy.json"
    "pbmm-backup-requirement:./custom-policies/backup-requirement-policy.json"
)

for policy_entry in "${CUSTOM_POLICIES[@]}"; do
    IFS=':' read -r policy_name policy_path <<< "$policy_entry"
    
    policy_display_name=$(jq -r '.properties.displayName' "$policy_path")
    print_message "$YELLOW" "Deploying: $policy_display_name"
    
    if [ "$TARGET_SCOPE" == "subscription" ]; then
        if az policy definition create \
            --name "$policy_name" \
            --subscription "$TARGET_ID" \
            --rules "$(jq -c '.properties.policyRule' $policy_path)" \
            --params "$(jq -c '.properties.parameters' $policy_path)" \
            --display-name "$(jq -r '.properties.displayName' $policy_path)" \
            --description "$(jq -r '.properties.description' $policy_path)" \
            --mode "$(jq -r '.properties.mode' $policy_path)" \
            --metadata "$(jq -c '.properties.metadata' $policy_path)" \
            &> /dev/null; then
            print_message "$GREEN" "  ✓ Successfully deployed"
        else
            print_message "$RED" "  ✗ Failed to deploy"
        fi
    else
        if az policy definition create \
            --name "$policy_name" \
            --management-group "$TARGET_ID" \
            --rules "$(jq -c '.properties.policyRule' $policy_path)" \
            --params "$(jq -c '.properties.parameters' $policy_path)" \
            --display-name "$(jq -r '.properties.displayName' $policy_path)" \
            --description "$(jq -r '.properties.description' $policy_path)" \
            --mode "$(jq -r '.properties.mode' $policy_path)" \
            --metadata "$(jq -c '.properties.metadata' $policy_path)" \
            &> /dev/null; then
            print_message "$GREEN" "  ✓ Successfully deployed"
        else
            print_message "$RED" "  ✗ Failed to deploy"
        fi
    fi
done

# Create enhanced initiative definition with custom policies
print_subsection "Preparing Policy Initiative"

cat > /tmp/pbmm-initiative-enhanced.json <<EOF
{
  "properties": {
    "displayName": "Canada Federal PBMM Regulatory Compliance",
    "policyType": "Custom",
    "description": "This initiative includes policies that address Canada Federal Protected B, Medium Integrity, Medium Availability (PBMM) security controls.",
    "metadata": {
      "version": "1.0.0",
      "category": "Regulatory Compliance",
      "source": "Custom - Canada Federal PBMM"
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
      },
      "logAnalyticsWorkspaceId": {
        "type": "String",
        "metadata": {
          "displayName": "Log Analytics Workspace ID",
          "description": "The workspace ID for Log Analytics workspace"
        }
      },
      "retentionDays": {
        "type": "Integer",
        "defaultValue": 365,
        "metadata": {
          "displayName": "Retention Days",
          "description": "Number of days to retain logs"
        }
      }
    },
    "policyDefinitions": [
      {
        "policyDefinitionReferenceId": "NetworkSegmentation",
        "policyDefinitionId": "${SCOPE}/providers/Microsoft.Authorization/policyDefinitions/pbmm-network-segmentation",
        "parameters": {
          "effect": { "value": "[parameters('effect')]" }
        }
      },
      {
        "policyDefinitionReferenceId": "DataResidency",
        "policyDefinitionId": "${SCOPE}/providers/Microsoft.Authorization/policyDefinitions/pbmm-data-residency",
        "parameters": {
          "effect": { "value": "Deny" }
        }
      },
      {
        "policyDefinitionReferenceId": "EncryptionInTransit",
        "policyDefinitionId": "${SCOPE}/providers/Microsoft.Authorization/policyDefinitions/pbmm-encryption-in-transit",
        "parameters": {
          "effect": { "value": "[parameters('effect')]" }
        }
      },
      {
        "policyDefinitionReferenceId": "KeyVaultSecurity",
        "policyDefinitionId": "${SCOPE}/providers/Microsoft.Authorization/policyDefinitions/pbmm-keyvault-security",
        "parameters": {
          "effect": { "value": "[parameters('effect')]" }
        }
      },
      {
        "policyDefinitionReferenceId": "BackupRequirement",
        "policyDefinitionId": "${SCOPE}/providers/Microsoft.Authorization/policyDefinitions/pbmm-backup-requirement",
        "parameters": {
          "effect": { "value": "AuditIfNotExists" }
        }
      },
      {
        "policyDefinitionReferenceId": "EnableAzureDefender",
        "policyDefinitionId": "/providers/Microsoft.Authorization/policyDefinitions/8e86a5b6-b9bd-49d1-8e21-4bb8a0862222",
        "parameters": {}
      },
      {
        "policyDefinitionReferenceId": "RequireMFAForOwners",
        "policyDefinitionId": "/providers/Microsoft.Authorization/policyDefinitions/aa633080-8b72-40c4-a2d7-d00c03e80bed",
        "parameters": {}
      },
      {
        "policyDefinitionReferenceId": "RequireStorageEncryption",
        "policyDefinitionId": "/providers/Microsoft.Authorization/policyDefinitions/404c3081-a854-4457-ae30-26a93ef643f9",
        "parameters": {
          "effect": { "value": "[parameters('effect')]" }
        }
      }
    ]
  }
}
EOF

# Deploy the policy initiative
print_message "$YELLOW" "Deploying PBMM Policy Initiative..."

if [ "$TARGET_SCOPE" == "subscription" ]; then
    if az policy set-definition create \
        --name "pbmm-regulatory-compliance" \
        --subscription "$TARGET_ID" \
        --definitions /tmp/pbmm-initiative-enhanced.json \
        &> /dev/null; then
        print_message "$GREEN" "  ✓ Successfully deployed PBMM Initiative"
    else
        print_message "$RED" "  ✗ Failed to deploy initiative"
        exit 1
    fi
else
    if az policy set-definition create \
        --name "pbmm-regulatory-compliance" \
        --management-group "$TARGET_ID" \
        --definitions /tmp/pbmm-initiative-enhanced.json \
        &> /dev/null; then
        print_message "$GREEN" "  ✓ Successfully deployed PBMM Initiative"
    else
        print_message "$RED" "  ✗ Failed to deploy initiative"
        exit 1
    fi
fi

# Assign the policy initiative if requested
if [ "$AUTO_ASSIGN" = true ]; then
    print_subsection "Assigning PBMM Policy Initiative"
    
    ASSIGNMENT_NAME="pbmm-compliance-assignment"
    ASSIGNMENT_DISPLAY_NAME="Canada Federal PBMM Compliance Assignment"
    
    # Create parameters file
    cat > /tmp/policy-params.json <<EOF
{
    "effect": { "value": "Audit" },
    "logAnalyticsWorkspaceId": { "value": "$LOG_ANALYTICS_WORKSPACE_ID" },
    "retentionDays": { "value": 365 }
}
EOF
    
    if az policy assignment create \
        --name "$ASSIGNMENT_NAME" \
        --display-name "$ASSIGNMENT_DISPLAY_NAME" \
        --scope "$SCOPE" \
        --policy-set-definition "pbmm-regulatory-compliance" \
        --params /tmp/policy-params.json \
        --location "canadacentral" \
        --assign-identity \
        &> /dev/null; then
        print_message "$GREEN" "  ✓ Successfully assigned PBMM Initiative"
        print_message "$YELLOW" "  Note: A managed identity has been created for this assignment."
        print_message "$YELLOW" "  You may need to assign appropriate RBAC roles to this identity."
    else
        print_message "$RED" "  ✗ Failed to assign initiative"
    fi
    
    # Cleanup temp file
    rm -f /tmp/policy-params.json
fi

# Cleanup temp file
rm -f /tmp/pbmm-initiative-enhanced.json

print_header "Deployment Complete!"

print_message "$YELLOW" "Next Steps:"
echo "1. Review the deployed policies in Azure Portal"
echo "2. If not auto-assigned, manually assign the initiative"
echo "3. Configure managed identity permissions if using DeployIfNotExists policies"
echo "4. Monitor compliance status in Azure Policy Compliance dashboard"
echo "5. Review and remediate non-compliant resources"
echo ""
