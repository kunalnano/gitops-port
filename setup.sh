#!/bin/bash

# GitOps-Port Demo Setup Script
# This script helps you configure the demo with your specific values

set -e

echo "🚀 GitOps-Port Demo Setup"
echo "========================="
echo ""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Get GitHub owner
echo -n "Enter your GitHub username/organization: "
read GITHUB_OWNER

# Get repository name
echo -n "Enter your repository name (default: gitops-port): "
read REPO_NAME
REPO_NAME=${REPO_NAME:-gitops-port}

# Port configuration
echo ""
echo "📊 Port.io Configuration"
echo -n "Do you have Port.io credentials? (y/n): "
read HAS_PORT

if [ "$HAS_PORT" = "y" ]; then
    echo -n "Enter your Port Client ID: "
    read -s PORT_CLIENT_ID
    echo ""
    echo -n "Enter your Port Client Secret: "
    read -s PORT_CLIENT_SECRET
    echo ""
    echo -n "Enter your Port Base URL (default: https://api.getport.io): "
    read PORT_BASE_URL
    PORT_BASE_URL=${PORT_BASE_URL:-https://api.getport.io}
fi

# ArgoCD configuration
echo ""
echo "🔄 ArgoCD Configuration"
echo -n "Is ArgoCD installed in your cluster? (y/n): "
read HAS_ARGOCD

if [ "$HAS_ARGOCD" = "n" ]; then
    echo -e "${YELLOW}Installing ArgoCD...${NC}"
    kubectl create namespace argocd 2>/dev/null || true
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
    echo -e "${GREEN}ArgoCD installed!${NC}"
    echo "Waiting for ArgoCD to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
fi

# Update files with actual values
echo ""
echo -e "${YELLOW}Updating configuration files...${NC}"

# Update Kubernetes manifests
find k8s -type f -name "*.yaml" -exec sed -i.bak "s/OWNER/${GITHUB_OWNER}/g" {} \;
find k8s -type f -name "*.yaml" -exec sed -i.bak "s/REPO/${REPO_NAME}/g" {} \;

# Update ArgoCD applications
find argo -type f -name "*.yaml" -exec sed -i.bak "s/OWNER/${GITHUB_OWNER}/g" {} \;
find argo -type f -name "*.yaml" -exec sed -i.bak "s/REPO/${REPO_NAME}/g" {} \;

# Update Port entities
find port -type f -name "*.yaml" -exec sed -i.bak "s/OWNER/${GITHUB_OWNER}/g" {} \;
find port -type f -name "*.yaml" -exec sed -i.bak "s/REPO/${REPO_NAME}/g" {} \;

# Update Port actions with GitHub org
find port/actions -type f -name "*.yaml" -exec sed -i.bak "s/{{ github_org }}/${GITHUB_OWNER}/g" {} \;

# Clean up backup files
find . -name "*.bak" -delete

echo -e "${GREEN}Configuration files updated!${NC}"

# Apply ArgoCD applications
if [ "$HAS_ARGOCD" = "y" ]; then
    echo ""
    echo -e "${YELLOW}Applying ArgoCD applications...${NC}"
    kubectl apply -f argo/app-dev.yaml
    kubectl apply -f argo/app-prod.yaml
    echo -e "${GREEN}ArgoCD applications created!${NC}"
    
    # Apply notifications config
    echo -n "Do you want to set up ArgoCD notifications? (y/n): "
    read SETUP_NOTIFICATIONS
    
    if [ "$SETUP_NOTIFICATIONS" = "y" ]; then
        echo -n "Enter your GitHub Personal Access Token (with repo scope): "
        read -s GITHUB_TOKEN
        echo ""
        
        # Update the notifications config with the token
        sed -i.bak "s/YOUR_GITHUB_PAT/${GITHUB_TOKEN}/g" argo/notifications-config.yaml
        kubectl apply -f argo/notifications-config.yaml
        rm argo/notifications-config.yaml.bak
        
        echo -e "${GREEN}ArgoCD notifications configured!${NC}"
    fi
fi

# GitHub Secrets setup
echo ""
echo "📝 GitHub Secrets Configuration"
echo "Please add the following secrets to your GitHub repository:"
echo "(Settings → Secrets and variables → Actions → New repository secret)"
echo ""

if [ "$HAS_PORT" = "y" ]; then
    echo "PORT_CLIENT_ID: ${PORT_CLIENT_ID:0:10}..."
    echo "PORT_CLIENT_SECRET: ***"
    echo "PORT_BASE_URL: $PORT_BASE_URL"
fi

echo ""
echo "Also set the following repository variable:"
echo "(Settings → Secrets and variables → Actions → Variables → New repository variable)"
echo "IMAGE_OWNER: $GITHUB_OWNER"

# Port setup instructions
if [ "$HAS_PORT" = "y" ]; then
    echo ""
    echo "📊 Port.io Setup Instructions"
    echo "1. Log into Port.io"
    echo "2. Import blueprints:"
    echo "   - port/blueprints/service-enhanced.yaml"
    echo "   - port/blueprints/argocd-app.yaml"
    echo "3. Import scorecards:"
    echo "   - port/scorecards/production-readiness.yaml"
    echo "   - port/scorecards/dora-metrics.yaml"
    echo "4. Import actions from port/actions/*.yaml"
fi

# Get ArgoCD password
if [ "$HAS_ARGOCD" = "y" ]; then
    echo ""
    echo "🔐 ArgoCD Access"
    echo "To access ArgoCD UI:"
    echo "1. Port forward: kubectl port-forward svc/argocd-server -n argocd 8080:443"
    echo "2. Username: admin"
    echo -n "3. Password: "
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d
    echo ""
fi

echo ""
echo -e "${GREEN}✅ Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. Commit and push your changes"
echo "2. Add GitHub secrets as listed above"
echo "3. Make a change in app/ to trigger the CI/CD pipeline"
echo "4. Access ArgoCD UI to see your deployments"
if [ "$HAS_PORT" = "y" ]; then
    echo "5. Log into Port.io to see your service catalog"
    echo "6. Try the self-service actions in Port"
fi
