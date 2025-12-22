# Local Kubernetes Setup Guide

This guide covers setting up a local Kubernetes environment to run the GitOps + Port.io demo without cloud resources.

## Choose Your Local Kubernetes Option

| Option | Pros | Cons | Best For |
|--------|------|------|----------|
| **Minikube** | Well-documented, add-ons ecosystem | Heavier resource usage | Full-featured local dev |
| **Kind** | Fast, lightweight, CI-friendly | Limited ingress support | Quick testing |
| **Rancher Desktop** | GUI, containerd/dockerd choice | Newer, less community content | Desktop users |
| **Docker Desktop** | Built-in K8s, familiar | Resource heavy, licensing | Existing Docker users |
| **k3s** | Lightweight, production-like | More manual setup | Edge/IoT simulation |

---

## Option 1: Minikube (Recommended)

### Install Minikube

```bash
# macOS
brew install minikube

# Linux
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Windows (PowerShell as Admin)
choco install minikube
```

### Start Cluster

```bash
# Start with recommended resources
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable required add-ons
minikube addons enable ingress
minikube addons enable metrics-server
minikube addons enable dashboard
```

### Access Services

```bash
# Get Minikube IP
minikube ip

# Or use tunnel for LoadBalancer services
minikube tunnel

# Access dashboard
minikube dashboard
```

---

## Option 2: Kind (Kubernetes in Docker)

### Install Kind

```bash
# macOS
brew install kind

# Linux
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.20.0/kind-linux-amd64
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind

# Windows
choco install kind
```

### Create Cluster with Ingress Support

```bash
# Create cluster config
cat <<EOF | kind create cluster --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  kubeadmConfigPatches:
  - |
    kind: InitConfiguration
    nodeRegistration:
      kubeletExtraArgs:
        node-labels: "ingress-ready=true"
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
    protocol: TCP
  - containerPort: 443
    hostPort: 443
    protocol: TCP
EOF
```

### Install NGINX Ingress for Kind

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml

# Wait for ingress controller
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=90s
```

---

## Option 3: Rancher Desktop

### Install Rancher Desktop

1. Download from [rancherdesktop.io](https://rancherdesktop.io/)
2. Install and launch
3. In Preferences:
   - Choose Kubernetes version (1.28+)
   - Select container runtime (dockerd or containerd)
   - Allocate resources (4 CPU, 8GB RAM recommended)

### Enable Ingress

```bash
# Rancher Desktop uses Traefik by default
# Or install NGINX ingress
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.2/deploy/static/provider/cloud/deploy.yaml
```

---

## Option 4: Docker Desktop

### Enable Kubernetes

1. Open Docker Desktop Settings
2. Go to Kubernetes tab
3. Check "Enable Kubernetes"
4. Click "Apply & Restart"

### Install Ingress Controller

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.2/deploy/static/provider/cloud/deploy.yaml
```

---

## Option 5: k3s (Lightweight)

### Install k3s

```bash
# Install k3s (includes Traefik ingress by default)
curl -sfL https://get.k3s.io | sh -

# Copy kubeconfig
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $(id -u):$(id -g) ~/.kube/config

# Or use NGINX instead of Traefik
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable traefik" sh -
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.2/deploy/static/provider/cloud/deploy.yaml
```

---

## Install Argo CD

### Deploy Argo CD

```bash
# Create namespace
kubectl create namespace argocd

# Install Argo CD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for pods
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
```

### Access Argo CD UI

```bash
# Port forward (easiest for local dev)
kubectl port-forward svc/argocd-server -n argocd 8080:443 &

# Get initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Access at https://localhost:8080
# Username: admin
# Password: (output from above command)
```

### Install Argo CD CLI (Optional)

```bash
# macOS
brew install argocd

# Linux
curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/latest/download/argocd-linux-amd64
sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd

# Login
argocd login localhost:8080 --username admin --password <password> --insecure
```

---

## Deploy the Demo Applications

### Apply Argo CD Applications

```bash
# Deploy dev environment
kubectl apply -f argo/app-dev.yaml

# Deploy prod environment
kubectl apply -f argo/app-prod.yaml

# Check sync status
argocd app list
```

### Verify Deployments

```bash
# Check namespaces created
kubectl get namespaces | grep demo

# Check deployments
kubectl get deployments -n demo-dev
kubectl get deployments -n demo-prod

# Check pods
kubectl get pods -n demo-dev
kubectl get pods -n demo-prod
```

---

## Configure Local DNS (Optional)

For ingress to work with hostnames, add entries to `/etc/hosts`:

```bash
# Get your cluster IP (varies by setup)
# Minikube: minikube ip
# Kind/Docker Desktop: 127.0.0.1
# k3s: your machine's IP

# Add to /etc/hosts
echo "127.0.0.1 demo-dev.local demo.local" | sudo tee -a /etc/hosts
```

Then update the ingress hostnames in overlays:

```bash
# Edit k8s/overlays/dev/ingress.yaml
# Change: demo-dev.example.com -> demo-dev.local

# Edit k8s/overlays/prod/ingress.yaml
# Change: demo.example.com -> demo.local
```

---

## Port.io Setup

### Create Port Account

1. Sign up at [getport.io](https://www.getport.io/)
2. Get your credentials from Settings > API Credentials
3. Note your:
   - Client ID
   - Client Secret
   - Base URL (usually `https://api.getport.io`)

### Configure GitHub Secrets

Add these secrets to your GitHub repository (Settings > Secrets > Actions):

```
PORT_CLIENT_ID=<your-client-id>
PORT_CLIENT_SECRET=<your-client-secret>
PORT_BASE_URL=https://api.getport.io
```

### Import Blueprints

You can import blueprints via Port UI or API:

```bash
# Using Port CLI (if installed)
port blueprint create --from-file port/blueprints/team.yaml
port blueprint create --from-file port/blueprints/environment.yaml
port blueprint create --from-file port/blueprints/service.yaml
port blueprint create --from-file port/blueprints/deployment.yaml
port blueprint create --from-file port/blueprints/api.yaml
port blueprint create --from-file port/blueprints/library.yaml
port blueprint create --from-file port/blueprints/cluster.yaml
```

Or trigger the GitHub workflow manually to sync all entities.

---

## Troubleshooting

### Common Issues

**Pods stuck in Pending:**
```bash
kubectl describe pod <pod-name> -n <namespace>
# Check for resource constraints or image pull issues
```

**Ingress not working:**
```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# Check ingress resources
kubectl get ingress -A

# Check if ingress class exists
kubectl get ingressclass
```

**Argo CD sync failed:**
```bash
# Check app status
argocd app get demo-dev

# Force sync
argocd app sync demo-dev --force

# Check events
kubectl get events -n demo-dev
```

**Port workflow failing:**
- Verify secrets are set correctly
- Check workflow runs in GitHub Actions tab
- Ensure Port blueprints exist before syncing entities

### Resource Cleanup

```bash
# Delete Argo CD apps
kubectl delete -f argo/app-dev.yaml
kubectl delete -f argo/app-prod.yaml

# Delete namespaces
kubectl delete namespace demo-dev demo-prod

# Stop local cluster
minikube stop  # or kind delete cluster
```

---

## Quick Start Summary

```bash
# 1. Start local Kubernetes (choose one)
minikube start --cpus=4 --memory=8192
minikube addons enable ingress

# 2. Install Argo CD
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 3. Deploy applications
kubectl apply -f argo/app-dev.yaml
kubectl apply -f argo/app-prod.yaml

# 4. Access Argo CD
kubectl port-forward svc/argocd-server -n argocd 8080:443 &
echo "Password: $(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"

# 5. Access demo app
minikube tunnel &
curl http://demo-dev.local/healthz
```
