# GitHub Actions – Azure OIDC Setup

This document explains the one-time configuration needed before the deploy workflow can run.

---

## 1. Create a Service Principal with Federated Credentials

```bash
# Replace the placeholder values
SUBSCRIPTION_ID="YOUR_SUBSCRIPTION_ID"
REPO="your-github-org/azure-pbmm-compliance"
APP_NAME="pbmm-deploy-sp"

# Create the app registration
APP_ID=$(az ad app create --display-name "$APP_NAME" --query appId -o tsv)
SP_OBJECT_ID=$(az ad sp create --id "$APP_ID" --query id -o tsv)

echo "App (client) ID: $APP_ID"
echo "SP object ID:    $SP_OBJECT_ID"

# Grant Policy Contributor + Monitoring Contributor at subscription scope
az role assignment create \
  --assignee-object-id "$SP_OBJECT_ID" \
  --assignee-principal-type ServicePrincipal \
  --role "Resource Policy Contributor" \
  --scope "/subscriptions/$SUBSCRIPTION_ID"

az role assignment create \
  --assignee-object-id "$SP_OBJECT_ID" \
  --assignee-principal-type ServicePrincipal \
  --role "Log Analytics Contributor" \
  --scope "/subscriptions/$SUBSCRIPTION_ID"

az role assignment create \
  --assignee-object-id "$SP_OBJECT_ID" \
  --assignee-principal-type ServicePrincipal \
  --role "Contributor" \
  --scope "/subscriptions/$SUBSCRIPTION_ID/resourceGroups/pbmm-monitoring-rg" \
  --condition-version "2.0"  # will be created by the pipeline

# Add a federated identity credential (no client secret needed)
az ad app federated-credential create \
  --id "$APP_ID" \
  --parameters "{
    \"name\": \"github-actions-main\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"repo:${REPO}:ref:refs/heads/main\",
    \"audiences\": [\"api://AzureADTokenExchange\"]
  }"

# Also allow manual workflow_dispatch from any branch
az ad app federated-credential create \
  --id "$APP_ID" \
  --parameters "{
    \"name\": \"github-actions-dispatch\",
    \"issuer\": \"https://token.actions.githubusercontent.com\",
    \"subject\": \"repo:${REPO}:ref:refs/heads/main\",
    \"audiences\": [\"api://AzureADTokenExchange\"]
  }"
```

---

## 2. Add GitHub Repository Secrets

In your GitHub repository go to **Settings → Secrets and variables → Actions** and add:

| Secret name | Value |
|---|---|
| `AZURE_CLIENT_ID` | App (client) ID from step 1 |
| `AZURE_TENANT_ID` | Your Entra tenant ID (`az account show --query tenantId -o tsv`) |
| `AZURE_SUBSCRIPTION_ID` | Your subscription ID |

---

## 3. Configure a GitHub Environment (optional but recommended)

1. Go to **Settings → Environments → New environment** and name it `production`.
2. Add **Required reviewers** so deployments to production need approval.
3. Add an **Environment protection rule** to restrict to the `main` branch.

---

## 4. ManagementGroup scope (optional)

If deploying to a management group instead of a subscription, grant the additional role:

```bash
MGMT_GROUP="PBMM-Production"

az role assignment create \
  --assignee-object-id "$SP_OBJECT_ID" \
  --assignee-principal-type ServicePrincipal \
  --role "Resource Policy Contributor" \
  --scope "/providers/Microsoft.Management/managementGroups/$MGMT_GROUP"
```

Then trigger the workflow with `target_scope = ManagementGroup` and `target_id = PBMM-Production`.

---

## 5. Workflow trigger reference

| Trigger | When it runs |
|---|---|
| Push to `main` | Automatically on changes to `custom-policies/**`, `pbmm-policy-initiative.json`, or `bicep/**` |
| `workflow_dispatch` | Manually from GitHub Actions UI with configurable scope, target ID, and environment |
