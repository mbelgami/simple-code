# simple-code

Frontend (nginx) → Backend (Node/Express) → PostgreSQL. This repo holds the application source and CI only; deployment config (Helm chart, ArgoCD, monitoring) lives in [simple-code-gitops](https://github.com/mbelgami/simple-code-gitops).

```
.github/workflows/ci.yaml     lint → build+scan → push to GHCR → bump image tag in the gitops repo
frontend/                     static UI on nginx-unprivileged (:8080)
backend/                      Express API (:3000) — /api/*, /metrics
```

## Flow

| Branch    | Image tag      | Written to (gitops repo)         | Deployed to |
|-----------|----------------|----------------------------------|-------------|
| `develop` | `<commit sha>` | `charts/my-app/values-dev.yaml`  | `my-app-dev`  |
| `main`    | `<commit sha>` | `charts/my-app/values-prod.yaml` | `my-app-prod` (gated by the `production` environment) |

Images are scanned with Trivy (HIGH/CRITICAL fail the build) **before** they're pushed to GHCR.

## Setup

1. GitHub → Settings → Environments: create `development` and `production` (add required reviewers to `production`).
2. Create a token that can push to the gitops repo — a fine-grained PAT scoped to `simple-code-gitops` with **Contents: read and write**, or a GitHub App token — and save it as the `GITOPS_TOKEN` secret (repo or environment level).
3. Optional: set the `GITOPS_REPO` repository variable if the gitops repo isn't `mbelgami/simple-code-gitops`.

## Notes

- Pin third-party GitHub Actions to commit SHAs before using this in production.
