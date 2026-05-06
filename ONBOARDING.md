# Onboarding Guide — P35 New Project Template

This repository is a [GitHub Template Repository](https://docs.github.com/en/repositories/creating-and-managing-repositories/creating-a-repository-from-a-template) for new projects on the P32 Operations Infrastructure Platform.

## Prerequisites

Before using this template, ensure you have access to:

- P32 platform cluster (`kubectl --kubeconfig ~/.kube/ops-lab.yaml get nodes`)
- Harbor registry (`harbor.lab.johndeedigital.ca`)
- Keycloak (`keycloak.lab.johndeedigital.ca`)
- Vault (`vault.lab.johndeedigital.ca`)
- The `ops-fleet` GitOps repository (where your manifests will live)

## Creating a New Project from This Template

### Step 1: Create your repository

Click **"Use this template"** on GitHub and create a new repository named `p35-<your-project-name>`.

Or via CLI:
```bash
gh repo create jknegt/p35-myproject --template jknegt/p35-template --public
```

### Step 2: Replace PROJECT_NAME placeholder

```bash
# Replace PROJECT_NAME with your actual project name throughout
find . -type f | xargs sed -i 's/PROJECT_NAME/myproject/g'
git add -A && git commit -m "chore: rename PROJECT_NAME to myproject"
```

### Step 3: Configure environment variables

```bash
cp .env.example .env.local
# Edit .env.local with your values
```

### Step 4: Set GitHub Actions secrets

In your new repository's Settings → Secrets and variables → Actions:
- `HARBOR_USERNAME` — Harbor robot account username
- `HARBOR_PASSWORD` — Harbor robot account token

### Step 5: Build and push the initial image

```bash
source .env.local
make push IMAGE_TAG=1.0.0
```

### Step 6: Create your namespace entry in ops-fleet

Add a Flux Kustomization to `ops-fleet/clusters/lab/` pointing to `./apps/myproject/stable`.

See [ops-fleet/clusters/lab/reference-app.yaml](https://github.com/jknegt/ops-fleet/blob/main/clusters/lab/reference-app.yaml) for the pattern.

### Step 7: Register Keycloak OIDC client

See `docs/keycloak-client-registration.md`.

### Step 8: Set up secrets

See `docs/vault-secret-injection.md`.

### Step 9: Configure database migrations

- Liquibase: edit `db/liquibase/V001__initial_schema.sql`
- Alembic: edit `db/alembic/versions/001_initial.py`

Choose one migration tool — the template includes scaffolds for both.

## Platform Services

| Service | URL |
|---------|-----|
| Keycloak | https://keycloak.lab.johndeedigital.ca |
| Vault | https://vault.lab.johndeedigital.ca |
| Harbor | https://harbor.lab.johndeedigital.ca |
| Grafana | https://grafana.lab.johndeedigital.ca |
| Headlamp | https://headlamp.lab.johndeedigital.ca |

## Blue/Green Deployments

This template uses Flagger for zero-downtime blue/green deployments. See `k8s/overlays/lab/canary.yaml`.

Promotions are triggered automatically when a new image tag satisfying `>=1.0.0` is pushed to Harbor and Flux ImagePolicy detects it. The `MetricTemplate error-rate-traefik` in `flagger-system` gates promotion on HTTP 5xx error rate < 5%.

## Support

Questions? Check the P32 documentation or open an issue in the ops-fleet repository.
