# GitOps Workshop with Port.io Developer Portal

A comprehensive end-to-end GitOps demo showcasing modern DevOps practices with Argo CD, GitHub Actions, Kubernetes, and Port.io software catalog integration.

## What This Demo Covers

| Topic | Components |
|-------|------------|
| **GitOps** | Argo CD, Kustomize overlays, Git as source of truth |
| **CI/CD** | GitHub Actions for testing, building, releasing |
| **Security** | CodeQL, Trivy (SCA & container), Gitleaks |
| **Developer Portal** | Port.io blueprints, entities, scorecards, self-service |
| **Local Dev** | Minikube, Kind, Rancher Desktop, Docker Desktop |

---

## Complete Setup Guide

Follow these steps in order to get the full workshop running.

### Prerequisites

Before starting, ensure you have:

- [ ] **Git** installed (`git --version`)
- [ ] **Docker** installed and running (`docker --version`)
- [ ] **kubectl** installed (`kubectl version --client`)
- [ ] **GitHub account** with a fork of this repo (or use the original)
- [ ] **Port.io account** - [Sign up free](https://www.getport.io/)

### Step 1: Fork and Clone the Repository

```bash
# Option A: Fork on GitHub first, then clone your fork
git clone https://github.com/YOUR_USERNAME/gitops-port.git
cd gitops-port

# Option B: Clone the original repo directly
git clone https://github.com/kunalnano/gitops-port.git
cd gitops-port
```

### Step 2: Set Up Local Kubernetes

Choose one of these options. **Minikube is recommended** for this workshop.

#### Option A: Minikube (Recommended)

```bash
# Install Minikube (macOS)
brew install minikube

# Install Minikube (Linux)
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Start cluster with recommended resources
minikube start --cpus=4 --memory=8192 --driver=docker

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server

# Verify cluster is running
kubectl cluster-info
kubectl get nodes
```

#### Option B: Kind (Kubernetes in Docker)

```bash
# Install Kind
brew install kind  # macOS
# or: go install sigs.k8s.io/kind@latest

# Create cluster with ingress support
cat <<EOF | kind create cluster --config=-
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
  extraPortMappings:
  - containerPort: 80
    hostPort: 80
  - containerPort: 443
    hostPort: 443
EOF

# Install NGINX ingress for Kind
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
```

#### Option C: Rancher Desktop or Docker Desktop

See [docs/LOCAL_SETUP.md](docs/LOCAL_SETUP.md) for detailed instructions.

### Step 3: Install Argo CD

```bash
# Create the argocd namespace
kubectl create namespace argocd

# Install Argo CD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for Argo CD to be ready (this takes 1-2 minutes)
echo "Waiting for Argo CD to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd

# Get the initial admin password
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
echo "Argo CD admin password: $ARGOCD_PASSWORD"
```

### Step 4: Access Argo CD UI

```bash
# Start port-forward in background
kubectl port-forward svc/argocd-server -n argocd 8080:443 &

# Open in browser
echo "Open https://localhost:8080 in your browser"
echo "Username: admin"
echo "Password: $ARGOCD_PASSWORD"
```

> **Note**: Accept the self-signed certificate warning in your browser.

### Step 5: Deploy the Demo Applications

```bash
# Deploy dev environment
kubectl apply -f argo/app-dev.yaml

# Deploy prod environment
kubectl apply -f argo/app-prod.yaml

# Verify applications are syncing
kubectl get applications -n argocd

# Watch the sync progress
kubectl get applications -n argocd -w
```

You should see both `demo-dev` and `demo-prod` applications syncing.

### Step 6: Verify Kubernetes Deployments

```bash
# Check namespaces were created
kubectl get namespaces | grep demo

# Check pods are running
kubectl get pods -n demo-dev
kubectl get pods -n demo-prod

# Test the application (dev)
kubectl port-forward svc/demo-app -n demo-dev 3000:80 &
curl http://localhost:3000
curl http://localhost:3000/healthz
```

### Step 7: Set Up Port.io

#### 7a. Get Port.io Credentials

1. Log in to [Port.io](https://app.getport.io/)
2. Click on your profile (bottom left) → **Settings**
3. Go to **Credentials** tab
4. Note your:
   - **Client ID**
   - **Client Secret**
5. Your Base URL is `https://api.getport.io`

#### 7b. Add GitHub Secrets

1. Go to your GitHub repo → **Settings** → **Secrets and variables** → **Actions**
2. Click **New repository secret** and add:

| Secret Name | Value |
|-------------|-------|
| `PORT_CLIENT_ID` | Your Port Client ID |
| `PORT_CLIENT_SECRET` | Your Port Client Secret |
| `PORT_BASE_URL` | `https://api.getport.io` |

#### 7c. Create Blueprints in Port.io

Before syncing entities, you need to create the blueprints in Port. You can do this via the Port UI:

1. Go to [Port.io Builder](https://app.getport.io/settings/data-model)
2. Click **+ Blueprint** for each of these (in order):

**Create blueprints in this order** (due to dependencies):

1. **Team** - Copy content from `port/blueprints/team.yaml`
2. **Environment** - Copy content from `port/blueprints/environment.yaml`
3. **Cluster** - Copy content from `port/blueprints/cluster.yaml`
4. **Library** - Copy content from `port/blueprints/library.yaml`
5. **Service** - Copy content from `port/blueprints/service.yaml`
6. **Deployment** - Copy content from `port/blueprints/deployment.yaml`
7. **API** - Copy content from `port/blueprints/api.yaml`

> **Tip**: In the Port UI, click "Edit JSON" to paste the YAML content directly.

#### 7d. Trigger the Port Sync Workflow

1. Go to your GitHub repo → **Actions** tab
2. Click on **Port Sync** workflow in the left sidebar
3. Click **Run workflow** → **Run workflow**
4. Wait for the workflow to complete (2-3 minutes)

#### 7e. Verify Entities in Port

1. Go to [Port.io Catalog](https://app.getport.io/organization/catalog)
2. You should see:
   - 6 Teams
   - 3 Environments
   - 7+ Services
   - And more...

### Step 8: Set Up Self-Service Actions (Optional)

To enable the self-service actions (Deploy, Scale, Rollback, etc.):

1. In Port.io, go to **Self-Service** → **Actions**
2. Click **+ Action**
3. For each action in `port/actions/`, configure:
   - Copy the action definition
   - Set the GitHub trigger to point to your repo

See [Port Actions Documentation](https://docs.getport.io/actions-and-automations/) for detailed setup.

### Step 9: Create Scorecards (Optional)

1. In Port.io, go to **Scorecards**
2. Click **+ Scorecard**
3. Create scorecards from the files in `port/scorecards/`:
   - `production-readiness.yaml`
   - `deployment-health.yaml`
   - `api-maturity.yaml`
   - `team-maturity.yaml`

---

## Troubleshooting

### Minikube won't start
```bash
# Reset Minikube
minikube delete
minikube start --cpus=4 --memory=8192 --driver=docker
```

### Argo CD pods not starting
```bash
# Check pod status
kubectl get pods -n argocd
kubectl describe pod <pod-name> -n argocd

# Check events
kubectl get events -n argocd --sort-by='.lastTimestamp'
```

### Port Sync workflow fails
- Verify secrets are correctly set in GitHub
- Check that blueprints exist in Port before syncing entities
- Look at the workflow logs in GitHub Actions for specific errors

### Application stuck in "Progressing"
```bash
# Check Argo CD app status
kubectl get applications -n argocd
kubectl describe application demo-dev -n argocd

# Force sync
kubectl patch application demo-dev -n argocd --type merge -p '{"operation":{"sync":{"force":true}}}'
```

---

## Repository Structure

```
├── app/                          # Demo Node.js/Express application
│   ├── src/index.js             # Main application
│   ├── test/app.test.js         # Unit tests
│   ├── Dockerfile               # Multi-stage container build
│   └── package.json
│
├── k8s/                          # Kubernetes manifests
│   ├── base/                    # Base deployment & service
│   └── overlays/
│       ├── dev/                 # Dev environment (1 replica)
│       └── prod/                # Prod environment (3 replicas)
│
├── argo/                         # Argo CD Application manifests
│   ├── app-dev.yaml
│   └── app-prod.yaml
│
├── port/                         # Port.io configuration
│   ├── blueprints/              # Entity schemas (7 blueprints)
│   ├── entities/                # Sample data (40+ entities)
│   ├── scorecards/              # Production readiness rules
│   └── actions/                 # Self-service actions (7 actions)
│
├── .github/workflows/            # GitHub Actions
│   ├── ci.yml                   # Test & build on PRs
│   ├── release.yml              # Build, push, bump manifests
│   ├── port-sync.yml            # Sync entities to Port
│   ├── security.yml             # Trivy & Gitleaks scans
│   ├── codeql.yml               # CodeQL analysis
│   ├── deploy.yml               # Port self-service deploy
│   ├── scale.yml                # Port self-service scale
│   ├── rollback.yml             # Port self-service rollback
│   ├── restart.yml              # Port self-service restart
│   └── scaffold-service.yml     # Port self-service new service
│
└── docs/
    └── LOCAL_SETUP.md           # Detailed local Kubernetes guide
```

---

## Port.io Software Catalog

### Blueprints (Entity Types)

| Blueprint | Description | Key Properties |
|-----------|-------------|----------------|
| **Team** | Engineering teams | name, slack_channel, oncall_schedule, manager |
| **Environment** | Deployment targets | type (dev/staging/prod), cluster, auto_deploy |
| **Service** | Microservices | language, tier, lifecycle, test_coverage, security_score |
| **Deployment** | Running instances | version, replicas, status, health_status |
| **API** | REST/GraphQL endpoints | type, authentication, rate_limit, deprecation_date |
| **Library** | Shared packages | language, package_manager, is_internal |
| **Cluster** | K8s clusters | provider, kubernetes_version, ingress_controller |

### Entity Relationships

```
┌─────────┐      owns       ┌─────────────┐     provides    ┌───────┐
│  Team   │────────────────▶│   Service   │───────────────▶│  API  │
└─────────┘                 └─────────────┘                 └───────┘
     │                            │
     │                            │ deployed to
     │ maintains                  ▼
     │                      ┌─────────────┐
     │                      │ Deployment  │
     │                      └─────────────┘
     │                            │
     ▼                            ▼
┌─────────┐                ┌─────────────┐
│ Library │                │ Environment │
└─────────┘                └─────────────┘
```

### Sample Data Included

- **6 Teams**: Platform, Commerce, Payments, Frontend, Data, Security
- **14 Services**: user-service, auth-service, order-service, payment-gateway, etc.
- **3 Environments**: Development, Staging, Production
- **8 Deployments**: Service instances across environments
- **6 APIs**: REST and GraphQL endpoints
- **4 Libraries**: Internal shared packages
- **1 Cluster**: Local development cluster

### Scorecards

| Scorecard | Blueprint | Rules |
|-----------|-----------|-------|
| **Production Readiness** | Service | Documentation, runbook, test coverage (60%+, 80%+), security score, PagerDuty, SLO target |
| **Deployment Health** | Deployment | Running status, healthy, multiple replicas, resource limits |
| **API Maturity** | API | Documentation, OpenAPI spec, authentication, rate limiting |
| **Team Maturity** | Team | Slack channel, email, on-call schedule, manager, cost center |

### Self-Service Actions

| Action | Blueprint | Description |
|--------|-----------|-------------|
| **Deploy Service** | Deployment | Deploy a service to an environment |
| **Scale Service** | Deployment | Scale replicas up or down |
| **Rollback Deployment** | Deployment | Rollback to a previous version |
| **Restart Service** | Deployment | Rolling restart of pods |
| **Promote to Prod** | Deployment | Promote staging to production (with approval) |
| **Create New Service** | Service | Scaffold a new microservice from template |
| **Run Security Scan** | Service | Trigger a security scan on demand |

---

## Workshop Scenarios

Once everything is set up, try these scenarios:

### Scenario 1: Visualize Your Catalog

1. Open Port.io dashboard
2. View service dependencies graph
3. Filter services by team, tier, or lifecycle
4. Check scorecard compliance across services

### Scenario 2: Deploy via Self-Service

1. In Port, navigate to a deployment entity
2. Click "Deploy Service" action
3. Select environment and image tag
4. Watch GitHub Action execute
5. See deployment status update in Port

### Scenario 3: Production Readiness Review

1. View the Production Readiness scorecard
2. Identify services missing documentation or runbooks
3. Check which services have low test coverage
4. See security scores across all services

### Scenario 4: Scaffold New Service

1. Click "Create New Service" action
2. Fill in: name, type, language, owner team
3. GitHub Action creates PR with:
   - Service directory structure
   - Kubernetes manifests
   - Port entity

### Scenario 5: Incident Response

1. View degraded deployments in Port
2. Use "Restart Service" action
3. Or "Rollback Deployment" to previous version
4. Track action execution in real-time

---

## CI/CD Pipeline

```
┌─────────┐     ┌─────────┐     ┌─────────┐     ┌─────────┐
│  Push   │────▶│   CI    │────▶│ Release │────▶│ GitOps  │
│  Code   │     │  Test   │     │  Build  │     │  Sync   │
└─────────┘     └─────────┘     └─────────┘     └─────────┘
                    │               │               │
                    ▼               ▼               ▼
              ┌─────────┐     ┌─────────┐     ┌─────────┐
              │ CodeQL  │     │  GHCR   │     │ Argo CD │
              │ Trivy   │     │  Push   │     │  Sync   │
              └─────────┘     └─────────┘     └─────────┘
                                   │
                                   ▼
                             ┌─────────┐
                             │ Bump    │
                             │ Image   │
                             │ PR      │
                             └─────────┘
```

## Security Features

- **CodeQL**: JavaScript security analysis
- **Trivy FS**: Dependency vulnerability scanning
- **Trivy Image**: Container image scanning
- **Gitleaks**: Secret detection
- **Dependabot**: Automated dependency updates

## Best Practices Demonstrated

1. **Immutable Images**: Tags with commit SHA
2. **GitOps Source of Truth**: All changes via Git
3. **Environment Parity**: Kustomize overlays
4. **Self-Healing**: Argo CD auto-sync with prune
5. **Security by Default**: Scans on every PR
6. **Developer Self-Service**: Port actions for common tasks
7. **Production Readiness**: Scorecards enforce standards

## Local Development

```bash
# Run the demo app locally
cd app && npm install && npm start
# Visit http://localhost:3000 and /healthz

# Run tests
npm test
```

## Cleanup

```bash
# Delete Argo CD applications
kubectl delete -f argo/app-dev.yaml
kubectl delete -f argo/app-prod.yaml

# Delete namespaces
kubectl delete namespace demo-dev demo-prod argocd

# Stop Minikube
minikube stop

# Or delete cluster entirely
minikube delete
```

## Links

- [Port.io Documentation](https://docs.getport.io/)
- [Argo CD Documentation](https://argo-cd.readthedocs.io/)
- [Kustomize Documentation](https://kustomize.io/)
- [Local Setup Guide](docs/LOCAL_SETUP.md)

## License

MIT
