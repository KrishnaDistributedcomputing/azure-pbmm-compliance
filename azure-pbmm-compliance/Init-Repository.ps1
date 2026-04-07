<#
.SYNOPSIS
    Initializes the Azure PBMM Compliance Git repository

.DESCRIPTION
    This script initializes a Git repository and optionally creates a GitHub repository
    for the PBMM compliance implementation.

.PARAMETER SkipGitHub
    Skip GitHub repository creation

.PARAMETER RepositoryName
    Name for the GitHub repository (default: azure-pbmm-compliance)

.PARAMETER Public
    Make the GitHub repository public (default: private)

.EXAMPLE
    .\Init-Repository.ps1

.EXAMPLE
    .\Init-Repository.ps1 -RepositoryName "my-pbmm-repo" -Public
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [switch]$SkipGitHub,

    [Parameter(Mandatory = $false)]
    [string]$RepositoryName = "azure-pbmm-compliance",

    [Parameter(Mandatory = $false)]
    [switch]$Public
)

$ErrorActionPreference = 'Stop'

Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "Azure PBMM Compliance Repository Setup" -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

# Function to write colored output
function Write-Success {
    param([string]$Message)
    Write-Host "✓ " -ForegroundColor Green -NoNewline
    Write-Host $Message
}

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ " -ForegroundColor Cyan -NoNewline
    Write-Host $Message
}

function Write-Warning {
    param([string]$Message)
    Write-Host "⚠ " -ForegroundColor Yellow -NoNewline
    Write-Host $Message
}

function Write-Failure {
    param([string]$Message)
    Write-Host "✗ " -ForegroundColor Red -NoNewline
    Write-Host $Message
}

# Check if Git is installed
try {
    $gitVersion = git --version
    Write-Success "Git is installed: $gitVersion"
}
catch {
    Write-Failure "Git is not installed"
    Write-Info "Install Git from: https://git-scm.com/downloads"
    exit 1
}

# Check if already a Git repository
if (Test-Path ".git") {
    Write-Warning "Git repository already initialized"
    $reinit = Read-Host "Do you want to reinitialize? This will remove existing Git history. (yes/no)"
    if ($reinit -ne "yes") {
        Write-Host "Exiting without changes"
        exit 0
    }
    Remove-Item -Path ".git" -Recurse -Force
}

# Initialize Git repository
Write-Info "Initializing Git repository..."
git init | Out-Null
Write-Success "Git repository initialized"

# Configure Git if needed
$gitName = git config user.name
if ([string]::IsNullOrEmpty($gitName)) {
    $name = Read-Host "Enter your name for Git commits"
    git config user.name "$name"
}

$gitEmail = git config user.email
if ([string]::IsNullOrEmpty($gitEmail)) {
    $email = Read-Host "Enter your email for Git commits"
    git config user.email "$email"
}

# Create initial commit
Write-Info "Creating initial commit..."
git add .
git commit -m @"
Initial commit: Azure PBMM Compliance Implementation

- Custom policy definitions for PBMM controls
- Policy initiative for comprehensive compliance
- Deployment automation (PowerShell & Bash)
- Complete documentation (Greenfield & Brownfield)
- Compliance mapping to ITSG-33 controls
"@ | Out-Null
Write-Success "Initial commit created"

# Create main branch
git branch -M main | Out-Null
Write-Success "Main branch created"

# GitHub repository creation
if (-not $SkipGitHub) {
    Write-Host ""
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host "GitHub Repository Setup" -ForegroundColor Cyan
    Write-Host "==================================================" -ForegroundColor Cyan
    Write-Host ""

    $createGitHub = Read-Host "Do you want to create a GitHub repository? (yes/no)"

    if ($createGitHub -eq "yes") {
        # Check if GitHub CLI is installed
        try {
            $ghVersion = gh --version
            Write-Success "GitHub CLI is installed"
        }
        catch {
            Write-Failure "GitHub CLI (gh) is not installed"
            Write-Info "Install from: https://cli.github.com/"
            Write-Info "After installation, run: gh auth login"
            Write-Host ""
            Write-Info "You can manually create the repository and add remote:"
            Write-Host "  1. Create repository on GitHub: https://github.com/new"
            Write-Host "  2. Add remote: git remote add origin https://github.com/USERNAME/REPO.git"
            Write-Host "  3. Push: git push -u origin main"
            exit 1
        }

        # Check authentication
        try {
            gh auth status | Out-Null
            Write-Success "Authenticated to GitHub"
        }
        catch {
            Write-Warning "Not authenticated to GitHub"
            Write-Info "Running GitHub authentication..."
            gh auth login
        }

        # Get repository details
        if ([string]::IsNullOrEmpty($RepositoryName)) {
            $RepositoryName = Read-Host "Enter repository name (default: azure-pbmm-compliance)"
            if ([string]::IsNullOrEmpty($RepositoryName)) {
                $RepositoryName = "azure-pbmm-compliance"
            }
        }

        $repoDesc = Read-Host "Enter repository description"
        if ([string]::IsNullOrEmpty($repoDesc)) {
            $repoDesc = "Canada Federal PBMM regulatory compliance implementation for Microsoft Azure"
        }

        $visibility = if ($Public) { "public" } else { "private" }

        # Create GitHub repository
        Write-Info "Creating GitHub repository: $RepositoryName"

        try {
            gh repo create $RepositoryName `
                --description $repoDesc `
                --$visibility `
                --source=. `
                --remote=origin `
                --push

            Write-Success "GitHub repository created and code pushed"

            # Get repository URL
            $repoUrl = gh repo view --json url -q .url

            Write-Host ""
            Write-Host "==================================================" -ForegroundColor Green
            Write-Success "Repository is ready!"
            Write-Host "==================================================" -ForegroundColor Green
            Write-Host ""
            Write-Info "Repository URL: $repoUrl"
            Write-Info "Clone with: git clone $repoUrl"
            Write-Host ""
        }
        catch {
            Write-Failure "Failed to create GitHub repository: $_"
            Write-Info "You can manually create it later and add remote:"
            Write-Host "  git remote add origin https://github.com/USERNAME/$RepositoryName.git"
            Write-Host "  git push -u origin main"
        }
    }
    else {
        Write-Host ""
        Write-Info "Skipping GitHub repository creation"
        Write-Info "To add remote later:"
        Write-Host "  git remote add origin https://github.com/USERNAME/REPO.git"
        Write-Host "  git push -u origin main"
    }
}

Write-Host ""
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""
Write-Success "Git repository initialized with all PBMM compliance files"
Write-Host ""
Write-Host "Next steps:"
Write-Host "1. Review the README.md for getting started"
Write-Host "2. Customize parameters.template.json for your environment"
Write-Host "3. Follow GREENFIELD-DEPLOYMENT.md or BROWNFIELD-DEPLOYMENT.md"
Write-Host "4. Deploy policies to your Azure environment"
Write-Host ""
Write-Info "For questions or issues, check CONTRIBUTING.md"
Write-Host ""
