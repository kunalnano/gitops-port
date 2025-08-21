GitOps Demo with Argo CD, GitHub Actions, Security Scans, and Port.io

Overview
- Simple Node/Express app containerized with Docker.
- Kubernetes manifests with Kustomize overlays for dev/prod.
- Argo CD Application manifests for GitOps sync.
- GitHub Actions for CI (test/build) and Release (build/push image + bump manifests via PR).
- Security pipelines: CodeQL, Trivy (FS and Image), and Gitleaks.
- Port.io blueprints/entities and a workflow template to sync data to Port.

Repo Layout
- `app/`: Demo service (Node.js + Express), tests, Dockerfile.
- `k8s/`: Base manifests and Kustomize overlays (`dev`, `prod`).
- `argo/`: Argo CD `Application` CRs pointing to overlays.
- `.github/workflows/`: CI, Release, Security, and Port sync workflows.
- `port/`: Example blueprint and entity definitions for Port.

Prerequisites
- Kubernetes cluster and Argo CD installed (namespace `argocd`).
- GitHub repository with Actions enabled and access to GHCR (GitHub Container Registry).
- Optional for Port: Port client credentials in repo secrets.

1) Fork and Replace Placeholders
- Replace `OWNER` and repo placeholders in:
  - `k8s/base/deployment.yaml` (image: `ghcr.io/OWNER/gitops-demo-app:...`)
  - `argo/app-*.yaml` (`repoURL: https://github.com/OWNER/REPO.git`)
- Or let the Release workflow update the image automatically based on your repo owner.

2) GitHub Actions, GHCR, and Image Owner variable
- No extra secrets are required to push to GHCR; `GITHUB_TOKEN` has `packages: write` in `release.yml`.
- On pushes to `main` that touch `app/**`:
  - Builds and pushes `ghcr.io/<your-owner>/gitops-demo-app:<short-sha>` and `:latest`.
  - Opens a PR that updates `k8s/base/deployment.yaml` to the new image tag.
- On PRs / pushes, `ci.yml` runs Node tests and a local docker build.
- Optional: Set repo variable `IMAGE_OWNER` (Settings → Variables → Actions) to override image owner; defaults to your GitHub org/user.

3) Security Pipelines
- `Security Scans` workflow runs:
  - Trivy FS scan (SCA) on the repo and uploads SARIF to the Security tab.
  - Gitleaks for secret detection; results uploaded as SARIF.
  - On push to main, Trivy scans the pushed image in GHCR.
- `CodeQL` workflow analyzes JavaScript code and reports security findings.

4) Argo CD Setup
- Edit `argo/app-dev.yaml` and `argo/app-prod.yaml`:
  - Set `spec.source.repoURL` to your fork.
  - Optionally set `targetRevision` to your default branch.
- Apply to your cluster:
  - `kubectl apply -n argocd -f argo/app-dev.yaml`
 - `kubectl apply -n argocd -f argo/app-prod.yaml`
- Argo CD will create namespaces (`demo-dev`, `demo-prod`) and sync overlays.

Ingress (NGINX)
- Each overlay includes an `Ingress` using the `nginx` ingress class.
- Hosts: `demo-dev.example.com` (dev) and `demo.example.com` (prod). Update these to your domains.
- Ensure your cluster has an ingress controller and DNS points to it.

5) Port.io Integration
- Files:
  - `port/blueprints/service.yaml`: Example blueprint for a service.
  - `port/entities/*.yaml`: Example entities for dev/prod.
  - `.github/workflows/port-sync.yml`: Workflow wired to Port’s official GitHub Action to upsert entities.
- To enable sync:
  - Create repo secrets: `PORT_CLIENT_ID`, `PORT_CLIENT_SECRET`, `PORT_BASE_URL` (e.g., `https://api.getport.io`).
  - The workflow upserts `demo-app-dev` and `demo-app-prod` entities using `port-labs/port-github-action@v1`.
  - Customize properties or extend the workflow to sync additional entities or blueprints.

6) Local Development
- Run locally:
  - `cd app && npm i && npm start`
  - Visit `http://localhost:3000` and health at `/healthz`.
- Test:
  - `cd app && npm test`

7) Best Practices Included
- Image immutability: Release workflow tags images with short SHA and updates manifests via PR for auditability.
- Environments via overlays: dev/prod kustomize overlays with different replica counts.
- Security by default: CodeQL, Trivy, and Gitleaks integrated; Dependabot for updates.
- GitOps source of truth: Argo CD tracks overlay paths; drift auto-heal + prune enabled.
- Port integration hooks: Blueprints + workflow template to bring software catalog and deploys together.

Next Ideas
- Add Ingress/Route/Certificate resources per environment.
- Add automated smoke tests post-deploy and Port events on deploy success/failure.
- Extend Port entities to map Argo CD app status and Trivy/CodeQL scores.
