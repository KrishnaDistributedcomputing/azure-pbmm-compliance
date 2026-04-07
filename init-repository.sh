#!/bin/bash

###############################################################################
# Azure PBMM Compliance Repository Initialization Script
# 
# This script initializes the Git repository and optionally creates a
# GitHub repository for the PBMM compliance implementation.
###############################################################################

set -e

echo "=================================================="
echo "Azure PBMM Compliance Repository Setup"
echo "=================================================="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✓${NC} $1"
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

# Check if we're already in a git repository
if [ -d ".git" ]; then
    print_warning "Git repository already initialized"
    read -p "Do you want to reinitialize? This will remove existing Git history. (yes/no): " reinit
    if [ "$reinit" != "yes" ]; then
        echo "Exiting without changes"
        exit 0
    fi
    rm -rf .git
fi

# Initialize Git repository
print_info "Initializing Git repository..."
git init
print_status "Git repository initialized"

# Configure Git if not already configured
if [ -z "$(git config user.name)" ]; then
    read -p "Enter your name for Git commits: " git_name
    git config user.name "$git_name"
fi

if [ -z "$(git config user.email)" ]; then
    read -p "Enter your email for Git commits: " git_email
    git config user.email "$git_email"
fi

# Create initial commit
print_info "Creating initial commit..."
git add .
git commit -m "Initial commit: Azure PBMM Compliance Implementation

- Custom policy definitions for PBMM controls
- Policy initiative for comprehensive compliance
- Deployment automation (PowerShell & Bash)
- Complete documentation (Greenfield & Brownfield)
- Compliance mapping to ITSG-33 controls
"
print_status "Initial commit created"

# Create main branch
git branch -M main
print_status "Main branch created"

# Ask about GitHub repository creation
echo ""
echo "=================================================="
echo "GitHub Repository Setup"
echo "=================================================="
echo ""

read -p "Do you want to create a GitHub repository? (yes/no): " create_github

if [ "$create_github" == "yes" ]; then
    # Check if GitHub CLI is installed
    if ! command -v gh &> /dev/null; then
        print_error "GitHub CLI (gh) is not installed"
        print_info "Install from: https://cli.github.com/"
        print_info "After installation, run: gh auth login"
        echo ""
        print_info "You can manually create the repository and add remote:"
        echo "  1. Create repository on GitHub: https://github.com/new"
        echo "  2. Add remote: git remote add origin https://github.com/USERNAME/REPO.git"
        echo "  3. Push: git push -u origin main"
        exit 1
    fi

    # Check if authenticated to GitHub
    if ! gh auth status &> /dev/null; then
        print_warning "Not authenticated to GitHub"
        print_info "Running GitHub authentication..."
        gh auth login
    fi

    # Get repository details
    read -p "Enter repository name (default: azure-pbmm-compliance): " repo_name
    repo_name=${repo_name:-azure-pbmm-compliance}

    read -p "Enter repository description: " repo_desc
    repo_desc=${repo_desc:-"Canada Federal PBMM regulatory compliance implementation for Microsoft Azure"}

    read -p "Make repository public? (yes/no, default: no): " repo_public
    visibility="private"
    if [ "$repo_public" == "yes" ]; then
        visibility="public"
    fi

    # Create GitHub repository
    print_info "Creating GitHub repository: $repo_name"
    
    if gh repo create "$repo_name" \
        --description "$repo_desc" \
        --$visibility \
        --source=. \
        --remote=origin \
        --push; then
        print_status "GitHub repository created and code pushed"
        
        # Get repository URL
        repo_url=$(gh repo view --json url -q .url)
        echo ""
        echo "=================================================="
        print_status "Repository is ready!"
        echo "=================================================="
        echo ""
        print_info "Repository URL: $repo_url"
        print_info "Clone with: git clone $repo_url"
        echo ""
    else
        print_error "Failed to create GitHub repository"
        print_info "You can manually create it later and add remote:"
        echo "  git remote add origin https://github.com/USERNAME/$repo_name.git"
        echo "  git push -u origin main"
    fi
else
    echo ""
    print_info "Skipping GitHub repository creation"
    print_info "To add remote later:"
    echo "  git remote add origin https://github.com/USERNAME/REPO.git"
    echo "  git push -u origin main"
fi

echo ""
echo "=================================================="
echo "Setup Complete!"
echo "=================================================="
echo ""
print_status "Git repository initialized with all PBMM compliance files"
echo ""
echo "Next steps:"
echo "1. Review the README.md for getting started"
echo "2. Customize parameters.template.json for your environment"
echo "3. Follow GREENFIELD-DEPLOYMENT.md or BROWNFIELD-DEPLOYMENT.md"
echo "4. Deploy policies to your Azure environment"
echo ""
print_info "For questions or issues, check CONTRIBUTING.md"
echo ""
