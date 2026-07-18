# 🚀 GitOps + Port.io Integration Demo

> **Showcase the power of Port.io as an Internal Developer Portal layer on top of GitOps workflows**

This project demonstrates how Port.io enhances GitOps practices by providing:
- 🎯 Developer self-service actions with proper guardrails
- 📊 Real-time service catalog synchronized with ArgoCD
- 📈 DORA metrics and production readiness scorecards
- 🔄 Automated rollback capabilities with audit trails
- 🔍 End-to-end visibility from code to production

## 🏗️ Architecture Overview

```mermaid
graph TB
    Dev[Developer] -->|Self-Service Actions| Port[Port.io Portal]
    Port -->|Triggers| GHA[GitHub Actions]
    GHA -->|Updates Manifests| Git[Git Repository]
    Git -->|Syncs| Argo[ArgoCD]
    Argo -->|Deploys| K8s[Kubernetes]
    Argo -->|Webhooks| GHA
    GHA -->|Updates Catalog| Port
    Security[Security Scans] -->|Updates Scores| Port
```

## ✨ Key Features

### 1. **Developer Self-Service Portal**
- **Deploy Service**: Version-controlled deployments with approval workflows
- **Rollback**: Emergency rollback with automatic PR and merge
- **Scale Service**: Adjust replicas with environment-specific limits
- **Sync ArgoCD**: Manual sync trigger with status tracking

### 2. **Software Catalog Integration**
- **Service Blueprint**: Enhanced with DORA metrics, security scores, and dependencies
- **ArgoCD App Blueprint**: Real-time sync and health status
- **Automatic Updates**: Catalog stays in sync via webhooks and GitHub Actions
- **Relationship Mapping**: Services linked to ArgoCD apps, dependencies tracked

### 3. **Production Readiness & Compliance**
- **Scorecards**: 
  - Production Readiness (health checks, runbooks, monitoring)
  - DORA Metrics (deployment frequency, lead time, MTTR)
  - Security Score (aggregated from Trivy, CodeQL, Gitleaks)
- **Automated Checks**: Pre-deployment validation
- **Audit Trail**: Complete history of deployments and changes

### 4. **Security Integration**
- **Trivy**: Container and filesystem vulnerability scanning
- **CodeQL**: Static code analysis
- **Gitleaks**: Secret detection
- **Security Score**: Aggregated in Port catalog

## 🚀 Quick Start

### Prerequisites
- Kubernetes cluster (local or cloud)
- GitHub account with Actions enabled
- Port.io account (free tier works)
- kubectl and git installed locally

### Setup

1. **Clone and Configure**
```bash
git clone https://github.com/kunalnano/gitops-port
cd gitops-port
./setup.sh  # Interactive setup script
```

2. **GitHub Secrets Required**
```yaml
PORT_CLIENT_ID: <your-port-client-id>
PORT_CLIENT_SECRET: <your-port-client-secret>
PORT_BASE_URL: https://api.getport.io
```

3. **GitHub Variables**
```yaml
IMAGE_OWNER: <your-github-username>  # For GHCR
```

4. **Apply ArgoCD Applications**
```bash
kubectl apply -f argo/app-dev.yaml
kubectl apply -f argo/app-prod.yaml
kubectl apply -f argo/notifications-config.yaml
```

5. **Import Port Configurations**
- Import blueprints: `port/blueprints/*.yaml`
- Import actions: `port/actions/*.yaml`
- Import scorecards: `port/scorecards/*.yaml`

## 📁 Project Structure

```
gitops-port/
├── app/                      # Demo Node.js application
│   ├── src/                  # Application source code
│   ├── test/                 # Tests
│   └── Dockerfile           
├── k8s/                      # Kubernetes manifests
│   ├── base/                 # Base Kustomize configuration
│   └── overlays/            
│       ├── dev/              # Development environment
│       └── prod/             # Production environment
├── argo/                     # ArgoCD configurations
│   ├── app-dev.yaml          # Dev application
│   ├── app-prod.yaml         # Prod application
│   └── notifications-config.yaml  # Webhook notifications
├── port/                     # Port.io configurations
│   ├── blueprints/           # Entity blueprints
│   │   ├── service-enhanced.yaml
│   │   └── argocd-app.yaml
│   ├── entities/             # Entity definitions
│   ├── actions/              # Self-service actions
│   │   ├── deploy-service.yaml
│   │   ├── rollback-service.yaml
│   │   └── scale-service.yaml
│   └── scorecards/           # Quality scorecards
│       ├── production-readiness.yaml
│       └── dora-metrics.yaml
├── .github/workflows/        # GitHub Actions
│   ├── ci.yml                # CI pipeline
│   ├── release.yml           # Build and push images
│   ├── security.yml          # Security scanning
│   ├── port-sync.yml         # Port catalog sync
│   ├── port-deploy.yml       # Port-triggered deployment
│   ├── port-rollback.yml     # Port-triggered rollback
│   └── argocd-webhook.yml    # ArgoCD event handler
└── setup.sh                  # Interactive setup script
```

## 🎮 Demo Scenarios

### Scenario 1: Developer Self-Service Deployment
1. Developer opens Port.io portal
2. Navigates to their service
3. Clicks "Deploy Service" action
4. Fills in version and reason
5. Port triggers GitHub Actions workflow
6. Workflow creates PR with manifest changes
7. PR auto-merges (or waits for approval in prod)
8. ArgoCD syncs changes
9. Port catalog updates automatically

### Scenario 2: Emergency Rollback
1. Production issue detected
2. Developer triggers "Rollback" action in Port
3. Specifies severity and reason
4. Workflow creates and auto-merges rollback PR
5. ArgoCD immediately syncs
6. Service restored to previous version
7. Incident logged in Port

### Scenario 3: Scaling Based on Load
1. Monitoring shows high traffic
2. Developer uses "Scale Service" action
3. Sets target replicas and duration
4. Changes applied via GitOps
5. Temporary scaling with automatic revert (if specified)

### Scenario 4: Security Vulnerability Response
1. Trivy detects critical vulnerability
2. Security score drops in Port
3. Service marked as "Needs Attention"
4. Team notified via Slack integration
5. Fix deployed through standard pipeline
6. Score automatically updates

## 📊 Metrics & Observability

### DORA Metrics Tracked
- **Deployment Frequency**: Tracked per service/environment
- **Lead Time**: Commit to production time
- **MTTR**: Time to recover from failures
- **Change Failure Rate**: Based on rollback frequency

### Production Readiness Criteria
- ✅ Health checks configured
- ✅ Runbook documentation
- ✅ Owner defined
- ✅ Monitoring setup (PagerDuty/Slack)
- ✅ Resource limits defined
- ✅ Multi-replica for HA
- ✅ Security score > 70

## 🔧 Advanced Configuration

### Custom Webhooks
Configure Port to receive webhooks from:
- ArgoCD sync events
- Kubernetes events
- CI/CD pipelines
- Security scanners

### Environment Promotion
Set up promotion workflows:
1. Dev → Staging (automatic)
2. Staging → Production (requires approval)
3. Hotfix → Production (emergency path)

### Cost Optimization
Track and optimize:
- Resource utilization
- Idle environments
- Over-provisioned services
- TTL for temporary resources

## 🤝 Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add your enhancements
4. Submit a pull request

## 📚 Resources

- [Port.io Documentation](https://docs.getport.io)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io)
- [GitOps Principles](https://www.gitops.tech)
- [DORA Metrics](https://dora.dev)

## 📝 License

MIT License - See LICENSE file for details

## 🙏 Acknowledgments

- Port.io team for the amazing platform
- ArgoCD community for GitOps tooling
- GitHub Actions for CI/CD capabilities

---

**Built with ❤️ to demonstrate the synergy between Port.io and GitOps**
