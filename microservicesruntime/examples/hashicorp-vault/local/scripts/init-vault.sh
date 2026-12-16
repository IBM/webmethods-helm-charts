#!/bin/sh
# Prepares Vault for the Microservices Runtime (local testing only, NOT for production):
#  - initializes and unseals Vault (1 unseal key, kept in /vault/init)
#  - enables AppRole, KV v2 (webMethods_secrets) and transit (webMethods_transit)
#  - stores example secrets, creates policy and AppRole
#  - logs in with the AppRole and writes the access token to /vault/token/vault-token
# The script is idempotent and can be re-run to unseal Vault and to create a fresh token.
set -eu

STATE=/vault/init/init.txt
TOKEN_FILE=/vault/token/vault-token

echo "Waiting for Vault ..."
while true; do
  rc=0
  vault status >/dev/null 2>&1 || rc=$?
  # 0 = unsealed, 2 = sealed, 1 = not reachable yet
  [ "$rc" -ne 1 ] && break
  sleep 2
done

if ! vault status -format=json | grep -q '"initialized": true'; then
  echo "Initializing Vault ..."
  vault operator init -key-shares=1 -key-threshold=1 > "$STATE"
fi

UNSEAL_KEY=$(awk '/Unseal Key 1:/ {print $NF}' "$STATE")
ROOT_TOKEN=$(awk '/Initial Root Token:/ {print $NF}' "$STATE")

if vault status -format=json | grep -q '"sealed": true'; then
  echo "Unsealing Vault ..."
  vault operator unseal "$UNSEAL_KEY" >/dev/null
fi

export VAULT_TOKEN="$ROOT_TOKEN"

echo "Configuring engines ..."
vault auth list   | grep -q '^approle/'              || vault auth enable approle
vault secrets list | grep -q '^webMethods_secrets/'  || vault secrets enable -version=2 -path=webMethods_secrets kv
vault secrets list | grep -q '^webMethods_transit/'  || vault secrets enable -path=webMethods_transit transit
vault write -f webMethods_transit/keys/genericCredsEncryptKey >/dev/null

echo "Writing example secrets ..."
vault kv put webMethods_secrets/default  username="Administrator" password="Vault-Manage-123" >/dev/null
vault kv put webMethods_secrets/database mysql_username="db_admin" mysql_password="S3cur3P@ss!" >/dev/null

echo "Writing policy and AppRole ..."
vault policy write access-policy - <<'EOF'
path "webMethods_secrets/data/default" {
  capabilities = ["create", "read", "patch", "update", "delete", "list"]
}
path "webMethods_secrets/data/database" {
  capabilities = ["read", "list"]
}
path "webMethods_transit/encrypt/genericCredsEncryptKey" {
  capabilities = ["update"]
}
path "webMethods_transit/decrypt/genericCredsEncryptKey" {
  capabilities = ["update"]
}
EOF
vault write auth/approle/role/webMethods_role token_policies="access-policy" token_ttl=24h token_max_ttl=72h >/dev/null

ROLE_ID=$(vault read -field=role_id auth/approle/role/webMethods_role/role-id)
SECRET_ID=$(vault write -f -field=secret_id auth/approle/role/webMethods_role/secret-id)
TOKEN=$(vault write -field=token auth/approle/login role_id="$ROLE_ID" secret_id="$SECRET_ID")

# No trailing newline, so that $file{} returns the plain token
printf '%s' "$TOKEN" > "$TOKEN_FILE"
chmod 644 "$TOKEN_FILE"

echo "Vault is ready. Access token written to $TOKEN_FILE"
