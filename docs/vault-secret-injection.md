# Vault Secret Injection Pattern

## Overview

The P32 platform uses HashiCorp Vault at `https://vault.lab.johndeedigital.ca` for secret management. Secrets are injected into Kubernetes pods via SOPS-encrypted secrets committed to the ops-fleet repository, or via Vault Agent injection.

## Option A: SOPS-Encrypted Kubernetes Secrets (recommended for lab)

### 1. Write your secret to Vault

```bash
vault kv put secret/PROJECT_NAME/app \
  database_password="<secret>" \
  api_key="<secret>"
```

### 2. Create a Kubernetes Secret manifest

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: PROJECT_NAME-secrets
  namespace: app-ns
type: Opaque
stringData:
  DATABASE_PASSWORD: "<secret>"
  API_KEY: "<secret>"
```

### 3. Encrypt with SOPS before committing

```bash
sops --encrypt --in-place k8s/base/secrets.yaml
```

The `.sops.yaml` file in the P32 project root configures which keys to use.

### 4. Reference in Deployment

```yaml
containers:
  - name: api
    envFrom:
      - secretRef:
          name: PROJECT_NAME-secrets
```

## Option B: Vault Agent Sidecar Injection

Add these annotations to your Deployment pod spec:

```yaml
annotations:
  vault.hashicorp.com/agent-inject: "true"
  vault.hashicorp.com/role: "PROJECT_NAME"
  vault.hashicorp.com/agent-inject-secret-config: "secret/PROJECT_NAME/app"
  vault.hashicorp.com/agent-inject-template-config: |
    {{- with secret "secret/PROJECT_NAME/app" -}}
    DATABASE_PASSWORD={{ .Data.data.database_password }}
    API_KEY={{ .Data.data.api_key }}
    {{- end }}
```

### Create Vault Policy and Kubernetes Auth Role

```bash
# Create policy
vault policy write PROJECT_NAME - <<EOF
path "secret/data/PROJECT_NAME/*" {
  capabilities = ["read"]
}
EOF

# Create Kubernetes auth role
vault write auth/kubernetes/role/PROJECT_NAME \
  bound_service_account_names=PROJECT_NAME \
  bound_service_account_namespaces=app-ns \
  policies=PROJECT_NAME \
  ttl=24h
```

## Vault Address

```
VAULT_ADDR=https://vault.lab.johndeedigital.ca
```
