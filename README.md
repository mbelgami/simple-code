# my-app — GitOps 3-tier boilerplate

Frontend (nginx) → Backend (Node/Express) → PostgreSQL, deployed to `dev` and `prod` via GitHub Actions + Helm + ArgoCD.

```
.github/workflows/ci.yaml     validate → build+scan → push → bump image tag in values-<env>.yaml
frontend/                     static UI on nginx-unprivileged (:8080)
backend/                      Express API (:3000) — /api/*, /metrics
charts/my-app/
  values.yaml                 shared defaults (secure pod/container contexts)
  values-dev.yaml             1 replica, minimal requests, ephemeral DB (emptyDir)
  values-prod.yaml            3 replicas, CPU/mem limits, anti-affinity, PDBs, StatefulSet+PVC, TLS, NetworkPolicies
  templates/_workload.tpl     generic Deployment/Service/PDB used by frontend + backend
argocd/                       AppProject + my-app-dev, my-app-prod, monitoring Applications
monitoring/servicemonitor.yaml  per-env ServiceMonitors (environment=dev|prod)
```

## Flow

| Branch    | Image tag      | Values file written | ArgoCD app    | Sync |
|-----------|----------------|---------------------|---------------|------|
| `develop` | `<commit sha>` | `values-dev.yaml`   | `my-app-dev`  | auto, prune + self-heal |
| `main`    | `<commit sha>` | `values-prod.yaml`  | `my-app-prod` | auto self-heal, no prune; gated by the `production` GitHub environment |

Images are scanned with Trivy (HIGH/CRITICAL fail the build) **before** they're pushed to GHCR.

## Setup

1. Replace `your-org/my-app` in `argocd/*.yaml` with your repo.
2. GitHub → Settings → Environments: create `development` and `production` (add required reviewers to `production`).
3. If `main`/`develop` are protected, `GITHUB_TOKEN` cannot push the tag bump. Use a GitHub App token or deploy key in the `promote` job, or allow the bot to bypass protection.
4. Cluster prerequisites: ingress-nginx, cert-manager with a `letsencrypt-prod` ClusterIssuer, kube-prometheus-stack (release label `kube-prometheus-stack`), ArgoCD.
5. Prod DB credentials (never in git):
   ```sh
   kubectl -n my-app-prod create secret generic my-app-prod-db-credentials \
     --from-literal=username=myapp --from-literal=password="$(openssl rand -base64 24)"
   ```
   Prefer External Secrets / Sealed Secrets for this in real clusters.
6. Bootstrap:
   ```sh
   kubectl apply -f argocd/
   ```
7. Dev access: map `dev.my-app.local` to the ingress controller IP in `/etc/hosts`.

## Local validation

```sh
for env in dev prod; do
  helm lint charts/my-app -f charts/my-app/values-$env.yaml
  helm template my-app-$env charts/my-app -f charts/my-app/values-$env.yaml | kubeconform -strict -summary -ignore-missing-schemas
done
```

## Notes

- Prod uses `requiredDuringScheduling` hostname anti-affinity, so it needs at least 3 schedulable nodes. Set `antiAffinity: soft` for smaller clusters.
- Namespaces are labeled `pod-security.kubernetes.io/enforce: restricted`. All workloads run non-root with read-only root filesystems and drop all capabilities.
- Pin third-party GitHub Actions to commit SHAs before using this in production.
