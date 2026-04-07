export interface AzureService {
  name: string
  role: string
  complianceNote: string
}

export interface PBMMControl {
  id: string
  family: string
  name: string
}

export interface DeploymentStep {
  step: number
  title: string
  azureCli: string
  powershell?: string
}

export interface UseCase {
  id: string
  title: string
  shortDescription: string
  fullDescription: string
  category: 'web' | 'vm' | 'storage' | 'container'
  categoryLabel: string
  difficulty: 'Foundational' | 'Intermediate' | 'Advanced'
  deployTime: string
  services: AzureService[]
  pbmmControls: PBMMControl[]
  complianceFeatures: string[]
  deploymentSteps: DeploymentStep[]
  bicepTemplate: string
  githubPath: string
}

export const USE_CASES: UseCase[] = [
  {
    id: '01-gov-web-portal',
    title: 'Government Web Portal',
    shortDescription:
      'App Service + Azure SQL + Key Vault, all connected via private endpoints in a PBMM-secured VNet with no public network access.',
    fullDescription:
      'Deploys a government-grade web portal on Azure App Service (HTTPS-only, TLS 1.2, system-assigned managed identity) backed by Azure SQL Database with transparent data encryption, AAD-only authentication, and advanced threat protection. All resources reside behind private endpoints in a secured Virtual Network. Audit logs are streamed to a Log Analytics workspace with 365-day retention.',
    category: 'web',
    categoryLabel: 'Web Application',
    difficulty: 'Intermediate',
    deployTime: '~15 min',
    services: [
      {
        name: 'Azure App Service',
        role: 'Web application host',
        complianceNote: 'HTTPS-only, TLS 1.2, managed identity, FTPS disabled, remote debug off',
      },
      {
        name: 'Azure SQL Database',
        role: 'Relational data store',
        complianceNote: 'TDE enabled, AAD-only auth, auditing to Log Analytics, ATP enabled',
      },
      {
        name: 'Azure Key Vault',
        role: 'Secrets and certificate manager',
        complianceNote: 'RBAC model, soft-delete 90 days, purge protection, private endpoint',
      },
      {
        name: 'Virtual Network + NSGs',
        role: 'Network boundary',
        complianceNote: 'App subnet + private endpoints subnet, NSGs deny internet inbound',
      },
      {
        name: 'Log Analytics Workspace',
        role: 'Centralized audit log destination',
        complianceNote: '365-day retention, local auth disabled, diagnostic settings on all resources',
      },
    ],
    pbmmControls: [
      { id: 'SC-8', family: 'System and Communications Protection', name: 'Transmission Confidentiality and Integrity' },
      { id: 'SC-28', family: 'System and Communications Protection', name: 'Protection of Information at Rest' },
      { id: 'AC-4', family: 'Access Control', name: 'Information Flow Enforcement' },
      { id: 'AU-2', family: 'Audit and Accountability', name: 'Audit Events' },
      { id: 'AU-12', family: 'Audit and Accountability', name: 'Audit Record Generation' },
      { id: 'SI-4', family: 'System and Information Integrity', name: 'Information System Monitoring' },
      { id: 'IA-2', family: 'Identification and Authentication', name: 'Identification and Auth — AAD-only SQL' },
      { id: 'SA-9', family: 'System and Services Acquisition', name: 'Data Residency — Canada regions only' },
    ],
    complianceFeatures: [
      'HTTPS-only enforced on App Service (SC-8)',
      'TLS 1.2 minimum across all services (SC-8)',
      'FTPS and remote debugging disabled',
      'Transparent Data Encryption on SQL Database (SC-28)',
      'AAD-only authentication — no local SQL passwords (IA-2)',
      'SQL audit logs streamed to Log Analytics, 365-day retention (AU-12)',
      'SQL Advanced Threat Protection enabled (SI-4)',
      'Key Vault soft delete (90 days) and purge protection (SC-12)',
      'Key Vault uses RBAC authorization, not access policies',
      'All resources on private endpoints — no public network access (AC-4)',
      'NSGs block inbound internet traffic on private subnets',
      'App Service uses managed identity — no stored credentials (IA-5)',
      'Resources restricted to canadacentral / canadaeast only (SA-9)',
    ],
    deploymentSteps: [
      {
        step: 1,
        title: 'Create resource group in Canada Central',
        azureCli: 'az group create --name pbmm-portal-rg --location canadacentral --tags compliance=PBMM',
        powershell: "New-AzResourceGroup -Name 'pbmm-portal-rg' -Location 'canadacentral' -Tag @{compliance='PBMM'}",
      },
      {
        step: 2,
        title: 'Deploy the Bicep template',
        azureCli:
          'az deployment group create \\\n  --resource-group pbmm-portal-rg \\\n  --template-file bicep/use-cases/01-gov-web-portal/main.bicep \\\n  --parameters appName=myportal sqlAadAdminLogin=admin@contoso.com sqlAadAdminObjectId=<aad-object-id>',
        powershell:
          "New-AzResourceGroupDeployment -ResourceGroupName 'pbmm-portal-rg' -TemplateFile 'bicep/use-cases/01-gov-web-portal/main.bicep' -appName 'myportal'",
      },
      {
        step: 3,
        title: 'Verify PBMM policy compliance',
        azureCli: 'az policy state trigger-scan --resource-group pbmm-portal-rg',
        powershell: "Start-AzPolicyComplianceScan -ResourceGroupName 'pbmm-portal-rg'",
      },
    ],
    bicepTemplate: 'bicep/use-cases/01-gov-web-portal/main.bicep',
    githubPath: 'tree/main/bicep/use-cases/01-gov-web-portal',
  },
  {
    id: '02-vm-workload',
    title: 'Protected B VM Workload',
    shortDescription:
      'Windows Server VM with customer-managed key (CMK) disk encryption, Azure Backup (365-day retention), and Azure Bastion as the sole access method — no public RDP.',
    fullDescription:
      'Deploys a Windows Server 2022 virtual machine with all disks encrypted using a customer-managed key (CMK) stored in Azure Key Vault Premium. The VM has no public IP; access is exclusively through Azure Bastion. Azure Backup is configured with a daily schedule and 365-day retention. All activity is forwarded to a Log Analytics workspace via the Azure Monitor Agent.',
    category: 'vm',
    categoryLabel: 'VM Workload',
    difficulty: 'Intermediate',
    deployTime: '~20 min',
    services: [
      {
        name: 'Windows Server 2022 VM',
        role: 'Compute workload',
        complianceNote: 'No public IP, no RDP from internet, CMK disk encryption, auto OS patching',
      },
      {
        name: 'Disk Encryption Set',
        role: 'Customer-managed key orchestration',
        complianceNote: 'HSM-backed RSA-4096 key, annual rotation, managed identity for Key Vault access',
      },
      {
        name: 'Azure Recovery Services Vault',
        role: 'Backup and restore',
        complianceNote: 'Daily backup, 365-day daily / 52-week / 12-month retention, geo-redundant storage',
      },
      {
        name: 'Azure Bastion (Standard)',
        role: 'Secure remote access',
        complianceNote: 'Replaces public RDP/SSH; all sessions proxied through Azure and audited',
      },
      {
        name: 'NSG',
        role: 'Network boundary protection',
        complianceNote: 'Denies RDP/SSH from internet; allows only Bastion-sourced connections',
      },
    ],
    pbmmControls: [
      { id: 'SC-28', family: 'System and Communications Protection', name: 'Protection of Information at Rest' },
      { id: 'SC-12', family: 'System and Communications Protection', name: 'Cryptographic Key Establishment and Management' },
      { id: 'CP-9', family: 'Contingency Planning', name: 'Information System Backup' },
      { id: 'AC-17', family: 'Access Control', name: 'Remote Access' },
      { id: 'SC-7', family: 'System and Communications Protection', name: 'Boundary Protection' },
      { id: 'SI-2', family: 'System and Information Integrity', name: 'Flaw Remediation — automatic OS patching' },
      { id: 'AU-2', family: 'Audit and Accountability', name: 'Audit Events' },
    ],
    complianceFeatures: [
      'OS and data disks encrypted with CMK (SC-28)',
      'CMK is an HSM-backed RSA-4096 key with annual rotation (SC-12)',
      'Key Vault purge protection prevents key deletion (SC-12)',
      'No public IP address assigned to the VM',
      'Azure Bastion is the only remote access path (AC-17)',
      'NSG blocks RDP/SSH from internet; Bastion subnet open (SC-7)',
      'Daily Azure Backup with 365-day retention (CP-9)',
      'Backup storage is geo-redundant across Canadian regions',
      'Azure Monitor Agent forwards logs to Log Analytics (AU-2)',
      'Automatic OS patching enabled (SI-2)',
      'VM system-assigned identity for Azure service access (IA-5)',
    ],
    deploymentSteps: [
      {
        step: 1,
        title: 'Create resource group',
        azureCli: 'az group create --name pbmm-vm-rg --location canadacentral --tags compliance=PBMM',
        powershell: "New-AzResourceGroup -Name 'pbmm-vm-rg' -Location 'canadacentral'",
      },
      {
        step: 2,
        title: 'Deploy VM workload template',
        azureCli:
          'az deployment group create \\\n  --resource-group pbmm-vm-rg \\\n  --template-file bicep/use-cases/02-vm-workload/main.bicep \\\n  --parameters adminUsername=pbmmadmin adminPassword=<secure-password>',
        powershell:
          "New-AzResourceGroupDeployment -ResourceGroupName 'pbmm-vm-rg' -TemplateFile 'bicep/use-cases/02-vm-workload/main.bicep'",
      },
      {
        step: 3,
        title: 'Verify backup protection is active',
        azureCli: 'az backup item list --resource-group pbmm-vm-rg --vault-name pbmm-rsv -o table',
        powershell:
          "Get-AzRecoveryServicesBackupItem -VaultId (Get-AzRecoveryServicesVault -ResourceGroupName 'pbmm-vm-rg').ID -WorkloadType 'VM'",
      },
    ],
    bicepTemplate: 'bicep/use-cases/02-vm-workload/main.bicep',
    githubPath: 'tree/main/bicep/use-cases/02-vm-workload',
  },
  {
    id: '03-secure-storage',
    title: 'Secure Data Storage',
    shortDescription:
      'Storage Account with customer-managed key encryption, private endpoint, public access disabled, blob soft delete, and full diagnostic logging.',
    fullDescription:
      'Deploys an Azure Storage Account configured for Protected B data: CMK encryption via Key Vault, HTTPS-only with TLS 1.2, all public access disabled, private endpoint in a secured VNet, blob soft delete (30-day), container soft delete, and immutability policy support. All operations are logged to a Log Analytics workspace with 365-day retention.',
    category: 'storage',
    categoryLabel: 'Data Storage',
    difficulty: 'Foundational',
    deployTime: '~10 min',
    services: [
      {
        name: 'Azure Storage Account',
        role: 'Protected B data store',
        complianceNote: 'HTTPS-only, TLS 1.2, CMK encryption, public access off, GRS redundancy',
      },
      {
        name: 'Azure Key Vault',
        role: 'CMK for storage encryption',
        complianceNote: 'Soft delete, purge protection, RBAC model, Storage service identity access',
      },
      {
        name: 'Private Endpoint (blob)',
        role: 'Private network access',
        complianceNote: 'All public blob traffic rejected; accessible only from the VNet',
      },
      {
        name: 'Private DNS Zone',
        role: 'Name resolution for private endpoint',
        complianceNote: 'privatelink.blob.core.windows.net routed through private network',
      },
    ],
    pbmmControls: [
      { id: 'SC-28', family: 'System and Communications Protection', name: 'Protection of Information at Rest' },
      { id: 'SC-8', family: 'System and Communications Protection', name: 'Transmission Confidentiality and Integrity' },
      { id: 'SA-9', family: 'System and Services Acquisition', name: 'Data Residency — Canada only' },
      { id: 'CP-9', family: 'Contingency Planning', name: 'Information System Backup — soft delete and GRS' },
      { id: 'AU-12', family: 'Audit and Accountability', name: 'Audit Record Generation' },
      { id: 'AC-4', family: 'Access Control', name: 'Information Flow Enforcement — private endpoint only' },
    ],
    complianceFeatures: [
      'Storage restricted to canadacentral / canadaeast (SA-9)',
      'HTTPS-only traffic enforced, TLS 1.2 minimum (SC-8)',
      'Customer-managed key (CMK) encryption via Key Vault (SC-28)',
      'Public blob access entirely disabled (AC-4)',
      'Private endpoint — storage accessible only from VNet (AC-4)',
      'Storage Account Firewall: deny all public, allow VNet only',
      'Blob soft delete enabled — 30-day retention (CP-9)',
      'Container soft delete enabled',
      'Geo-redundant storage (GRS) for disaster recovery (CP-9)',
      'Diagnostic logs streamed to Log Analytics — 365 days (AU-12)',
      'Allow shared key access disabled — AAD auth only (IA-2)',
    ],
    deploymentSteps: [
      {
        step: 1,
        title: 'Create resource group',
        azureCli: 'az group create --name pbmm-storage-rg --location canadacentral --tags compliance=PBMM',
      },
      {
        step: 2,
        title: 'Deploy secure storage template',
        azureCli:
          'az deployment group create \\\n  --resource-group pbmm-storage-rg \\\n  --template-file bicep/use-cases/03-secure-storage/main.bicep \\\n  --parameters storageAccountName=pbmmdata001',
      },
      {
        step: 3,
        title: 'Verify no public access',
        azureCli:
          'az storage account show \\\n  --name pbmmdata001 \\\n  --resource-group pbmm-storage-rg \\\n  --query "publicNetworkAccess" -o tsv',
      },
    ],
    bicepTemplate: 'bicep/use-cases/03-secure-storage/main.bicep',
    githubPath: 'tree/main/bicep/use-cases/03-secure-storage',
  },
  {
    id: '04-container-workload',
    title: 'Containerized API Workload',
    shortDescription:
      'Azure Container Apps in a VNet-injected environment with a private Container Registry, managed identity image pull, and Key Vault-backed secrets — zero stored credentials.',
    fullDescription:
      'Deploys a container-based workload on Azure Container Apps within a VNet-injected environment. Images are pulled from a private Azure Container Registry using a user-assigned managed identity (admin account disabled). Application secrets are stored in Azure Key Vault and surfaced as environment variables through managed identity secret references — no credentials are stored in code or configuration.',
    category: 'container',
    categoryLabel: 'Container Workload',
    difficulty: 'Advanced',
    deployTime: '~25 min',
    services: [
      {
        name: 'Azure Container Registry (Premium)',
        role: 'Private container image registry',
        complianceNote: 'Admin account disabled, managed identity pull, content trust, vulnerability scanning',
      },
      {
        name: 'Container Apps Environment',
        role: 'Managed container runtime',
        complianceNote: 'VNet-injected, workload profiles, internal-only ingress available',
      },
      {
        name: 'Container App',
        role: 'Runs the containerized service',
        complianceNote: 'User-assigned managed identity, Key Vault secret references, HTTPS ingress',
      },
      {
        name: 'Azure Key Vault',
        role: 'Secrets management',
        complianceNote: 'RBAC model, soft delete, purge protection — secrets never in deployment params',
      },
      {
        name: 'VNet + NSGs',
        role: 'Network isolation',
        complianceNote: 'Dedicated /21 subnet for Container Apps environment; NSG restricts egress',
      },
    ],
    pbmmControls: [
      { id: 'SC-8', family: 'System and Communications Protection', name: 'Transmission Confidentiality and Integrity' },
      { id: 'SC-28', family: 'System and Communications Protection', name: 'Protection of Information at Rest' },
      { id: 'AC-4', family: 'Access Control', name: 'Information Flow Enforcement' },
      { id: 'IA-5', family: 'Identification and Authentication', name: 'Authenticator Management — no stored credentials' },
      { id: 'SI-2', family: 'System and Information Integrity', name: 'Flaw Remediation — image vulnerability scanning' },
      { id: 'AU-12', family: 'Audit and Accountability', name: 'Audit Record Generation' },
      { id: 'SA-9', family: 'System and Services Acquisition', name: 'Data Residency — Canada regions only' },
    ],
    complianceFeatures: [
      'ACR admin account disabled — AAD/managed identity only (IA-5)',
      'Image pull via user-assigned managed identity — no password (IA-5)',
      'ACR Premium with content trust and Defender vulnerability scanning (SI-2)',
      'Container Apps deployed in VNet-injected environment (AC-4)',
      'Application secrets sourced from Key Vault, not env vars (IA-5)',
      'Managed identity for all Azure service authentication (IA-5)',
      'HTTPS-only ingress with TLS 1.2 (SC-8)',
      'Key Vault soft delete and purge protection enabled (SC-28)',
      'Container app logs forwarded to Log Analytics (AU-12)',
      'Resources deployed only in Canadian regions (SA-9)',
      'NSG restricts Container Apps subnet egress to known endpoints (AC-4)',
    ],
    deploymentSteps: [
      {
        step: 1,
        title: 'Create resource group',
        azureCli: 'az group create --name pbmm-container-rg --location canadacentral --tags compliance=PBMM',
      },
      {
        step: 2,
        title: 'Deploy container workload template',
        azureCli:
          'az deployment group create \\\n  --resource-group pbmm-container-rg \\\n  --template-file bicep/use-cases/04-container-workload/main.bicep \\\n  --parameters acrName=pbmmacr appName=pbmmapi',
      },
      {
        step: 3,
        title: 'Push your container image',
        azureCli:
          'az acr login --name pbmmacr\ndocker tag myapp:latest pbmmacr.azurecr.io/myapp:latest\ndocker push pbmmacr.azurecr.io/myapp:latest',
      },
      {
        step: 4,
        title: 'Update Container App to use new image',
        azureCli:
          'az containerapp update \\\n  --name pbmmapi \\\n  --resource-group pbmm-container-rg \\\n  --image pbmmacr.azurecr.io/myapp:latest',
      },
    ],
    bicepTemplate: 'bicep/use-cases/04-container-workload/main.bicep',
    githubPath: 'tree/main/bicep/use-cases/04-container-workload',
  },
]

export function getUseCase(id: string): UseCase | undefined {
  return USE_CASES.find((uc) => uc.id === id)
}

export const CATEGORY_COLORS: Record<string, string> = {
  web: 'bg-blue-100 text-blue-800',
  vm: 'bg-orange-100 text-orange-800',
  storage: 'bg-green-100 text-green-800',
  container: 'bg-purple-100 text-purple-800',
}

export const CATEGORY_ICONS: Record<string, string> = {
  web: '🌐',
  vm: '🖥️',
  storage: '💾',
  container: '📦',
}

export const DIFFICULTY_COLORS: Record<string, string> = {
  Foundational: 'bg-green-100 text-green-700',
  Intermediate: 'bg-yellow-100 text-yellow-700',
  Advanced: 'bg-red-100 text-red-700',
}
