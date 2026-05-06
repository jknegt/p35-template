# Keycloak OIDC Client Registration Pattern

## Overview

This document describes how to register your application as an OIDC client in the P32 Keycloak instance at `https://keycloak.lab.johndeedigital.ca`.

## Prerequisites

- Keycloak admin credentials (from `.env.lab`: `KEYCLOAK_ADMIN_PASSWORD`)
- Your application's redirect URI (e.g. `https://PROJECT_NAME.lab.johndeedigital.ca/callback`)

## Steps

### 1. Register the client via Keycloak Admin REST API

```bash
# Get admin token
ADMIN_TOKEN=$(curl -sk -X POST \
  "https://keycloak.lab.johndeedigital.ca/realms/master/protocol/openid-connect/token" \
  -d "client_id=admin-cli" \
  -d "username=admin" \
  -d "password=${KEYCLOAK_ADMIN_PASSWORD}" \
  -d "grant_type=password" | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

# Create client
curl -sk -X POST \
  "https://keycloak.lab.johndeedigital.ca/admin/realms/lab/clients" \
  -H "Authorization: Bearer $ADMIN_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "clientId": "PROJECT_NAME",
    "protocol": "openid-connect",
    "publicClient": false,
    "standardFlowEnabled": true,
    "directAccessGrantsEnabled": false,
    "redirectUris": ["https://PROJECT_NAME.lab.johndeedigital.ca/*"],
    "webOrigins": ["https://PROJECT_NAME.lab.johndeedigital.ca"]
  }'
```

### 2. Retrieve the client secret

```bash
CLIENT_ID=$(curl -sk \
  "https://keycloak.lab.johndeedigital.ca/admin/realms/lab/clients?clientId=PROJECT_NAME" \
  -H "Authorization: Bearer $ADMIN_TOKEN" | python3 -c "import sys,json; print(json.load(sys.stdin)[0]['id'])")

CLIENT_SECRET=$(curl -sk \
  "https://keycloak.lab.johndeedigital.ca/admin/realms/lab/clients/${CLIENT_ID}/client-secret" \
  -H "Authorization: Bearer $ADMIN_TOKEN" | python3 -c "import sys,json; print(json.load(sys.stdin)['value'])")

echo "KEYCLOAK_CLIENT_SECRET=$CLIENT_SECRET"
```

### 3. Store the client secret in Vault

```bash
vault kv put secret/PROJECT_NAME/keycloak \
  client_id="PROJECT_NAME" \
  client_secret="$CLIENT_SECRET" \
  realm_url="https://keycloak.lab.johndeedigital.ca/realms/lab"
```

### 4. Configure your application

Add to your application's environment via Kubernetes Secret or Vault injection:

```
KEYCLOAK_REALM_URL=https://keycloak.lab.johndeedigital.ca/realms/lab
KEYCLOAK_CLIENT_ID=PROJECT_NAME
KEYCLOAK_CLIENT_SECRET=<from vault>
```

## OIDC Discovery Endpoint

```
https://keycloak.lab.johndeedigital.ca/realms/lab/.well-known/openid-configuration
```
