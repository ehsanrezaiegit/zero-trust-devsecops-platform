#!/usr/bin/env sh
set -eu

export VAULT_ADDR="http://127.0.0.1:8200"
export VAULT_TOKEN="${VAULT_DEV_TOKEN:-root}"

vault auth enable approle 2>/dev/null || true

vault policy write app-runtime-policy - <<'POLICY'
path "database/creds/readonly-role" {
  capabilities = ["read"]
}
path "sys/leases/renew" {
  capabilities = ["update"]
}
POLICY

vault secrets enable database 2>/dev/null || true

vault write database/config/postgres-main \
  plugin_name=postgresql-database-plugin \
  allowed_roles="readonly-role" \
  connection_url="postgresql://{{username}}:{{password}}@postgres:5432/secureapp?sslmode=disable" \
  username="root_admin" \
  password="${DB_ROOT_PASSWORD:-local_dev_bootstrap_only}"

vault write database/roles/readonly-role \
  db_name=postgres-main \
  creation_statements="CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}'; GRANT CONNECT ON DATABASE secureapp TO \"{{name}}\"; GRANT USAGE ON SCHEMA public TO \"{{name}}\"; GRANT SELECT ON ALL TABLES IN SCHEMA public TO \"{{name}}\";" \
  default_ttl="1h" \
  max_ttl="24h"

vault write auth/approle/role/api-service \
  token_policies="app-runtime-policy" \
  token_ttl="15m" \
  token_max_ttl="1h" \
  secret_id_ttl="24h"

ROLE_ID=$(vault read -field=role_id auth/approle/role/api-service/role-id)
SECRET_ID=$(vault write -f -field=secret_id auth/approle/role/api-service/secret-id)

printf 'VAULT_ROLE_ID=%s\nVAULT_SECRET_ID=%s\n' "$ROLE_ID" "$SECRET_ID" > /vault/file/approle.env
chmod 600 /vault/file/approle.env
echo "Vault Dynamic DB role & AppRole initialized."
