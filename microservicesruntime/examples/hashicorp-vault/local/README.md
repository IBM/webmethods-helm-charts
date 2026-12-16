# Test MSR with HashiCorp Vault locally (Docker Compose)

This folder contains a Docker Compose setup with a HashiCorp Vault server (HTTPS) and a webMethods Microservices Runtime (MSR) **12.1 or later**. The MSR reads its secrets from Vault by using `$vault{}` in `application.properties`. The Vault connection properties and `$vault{}` references are the same as in the [Kubernetes example](../README.md), so you can test them locally before you deploy them with Helm. The token handling differs: the Kubernetes example uses the Vault Agent Injector, this setup uses an AppRole token that is written by a script.

> **Local testing only.** Vault runs with file storage, a single unseal key, and the unseal key and root token are stored in a Docker volume. Do not use this setup in production.

## Contents

| File | Description |
|---|---|
| [`docker-compose.yml`](./docker-compose.yml) | Defines `vault-certs`, `vault`, `vault-init` and `msr`. |
| [`application.properties`](./application.properties) | MSR configuration with the Vault connections and `$vault{}` references. |
| [`config/vault.hcl`](./config/vault.hcl) | Vault server configuration (TLS listener, file storage). |
| [`scripts/gen-certs.sh`](./scripts/gen-certs.sh) | Creates a self-signed certificate for Vault (`DNS:vault`, `DNS:localhost`, `IP:127.0.0.1`). |
| [`scripts/init-vault.sh`](./scripts/init-vault.sh) | Initializes and unseals Vault, enables the engines, writes the secrets, policy and AppRole, and creates the token for the MSR. |

## What is set up

```mermaid
flowchart LR
  C[vault-certs<br/>one-shot] --> V[vault]
  V --> I[vault-init<br/>one-shot]
  I -- token file --> M[msr]
  C -- vault_cert.pem --> M
  M -- HTTPS --> V
```

1. `vault-certs` creates `certs/vault_cert.pem` and `certs/vault_key.pem`.
2. `vault` starts with the TLS listener on port 8200.
3. `vault-init` initializes and unseals Vault and creates:
   - the KV v2 engine `webMethods_secrets` with the secrets
     - `webMethods_secrets/default`: `username=Administrator`, `password=Vault-Manage-123`
     - `webMethods_secrets/database`: `mysql_username=db_admin`, `mysql_password=S3cur3P@ss!`
   - the transit engine `webMethods_transit` with the key `genericCredsEncryptKey`
   - the policy `access-policy` and the AppRole `webMethods_role`
   - an access token of the AppRole, written to a volume that is mounted into the MSR as `/etc/vault/token/vault-token`
4. `msr` starts after `vault-init` has completed.

## Prerequisites

- Docker with Docker Compose v2 (`docker compose`).
- Access to the MSR 12.1+ image. The default is `ibmwebmethods.azurecr.io/webmethods-microservicesruntime:12.1` from the [IBM webMethods Container Registry](https://containers.webmethods.io). Log in with `docker login ibmwebmethods.azurecr.io`, or set `MSR_IMAGE` to another image or tag (for example one that is already available locally).

## Test steps

### 1. Start the environment

```bash
cd microservicesruntime/examples/hashicorp-vault/local

# Optional: use another MSR image or Vault version
# export MSR_IMAGE=<registry>/webmethods-microservicesruntime:<tag>
# export VAULT_IMAGE=docker.io/hashicorp/vault:1.18

docker compose up -d
docker compose logs -f vault-init msr
```

Wait until `vault-init` prints `Vault is ready.` and the MSR log shows that the server has started.

### 2. Review the Vault connection in application.properties

[`application.properties`](./application.properties) configures two connections. The address comes from the environment variable, the token from the file written by `vault-init`, and the certificate from the mounted file:

```properties
vault.connection1.type=com.webmethods.is.vault.hashicorp.HashiCorpVaultConnection
vault.connection1.enabled=true
vault.connection1.primary=true
vault.connection1.properties.SECRET_MOUNT_POINT=webMethods_secrets
vault.connection1.properties.SECRET_BASE_PATH=default
vault.connection1.properties.TRANSIT_MOUNT_POINT=webMethods_transit
vault.connection1.properties.ENCRYPTION_KEY=genericCredsEncryptKey
vault.connection1.properties.VAULT_ADDR=$env{VAULT_ADDR}
vault.connection1.properties.VAULT_TOKEN=$file{"/etc/vault/token/vault-token"}
vault.connection1.properties.TLS_CERT_FILE=$file{"/etc/vault/tls/vault_cert.pem"}
# connection2 (primary=false, SECRET_BASE_PATH=database) is configured the same way
```

> The MSR documentation uses `$env{VAULT_TOKEN}` for the token. This setup uses `$file{}` instead, because the token is created during startup of the environment. If you prefer an environment variable, add `VAULT_TOKEN` to the `msr` service and use `$env{VAULT_TOKEN}`.

### 3. Secrets referenced with `$vault{}`

```properties
user.Administrator.password=$vault{password}
globalvariable.dbUsername.value=$vault{connection2#mysql_username}
globalvariable.dbPassword.value=$vault{connection2#mysql_password}
```

- `$vault{password}` is resolved with the **primary** connection (`connection1`, `webMethods_secrets/default`).
- `$vault{connection2#mysql_username}` is resolved with the **non-primary** connection `connection2` (`webMethods_secrets/database`).

### 4. Verify

**Administrator password from Vault.** Open the Integration Server Administrator at <http://localhost:5555> and log in as `Administrator` with the password `Vault-Manage-123`. The default password `manage` must no longer work.

**Global variables.** In the Administrator, go to *Settings > Global Variables* and check that `dbUsername` and `dbPassword` exist. The `dbUsername` value is `db_admin`.

**Secrets in Vault.** Open the Vault UI at <https://localhost:8200> (accept the self-signed certificate, or use `certs/vault_cert.pem` as CA). To sign in with the root token, get it with:

```bash
docker compose run --rm --no-deps --entrypoint cat vault-init /vault/init/init.txt
```

Or use the Vault CLI in the container:

```bash
docker compose exec -e VAULT_TOKEN=<Initial Root Token> vault vault kv get webMethods_secrets/database
```

### 5. Change a secret and see it picked up

Secrets are cached by the MSR (`secretsCache.ttlSeconds=300`) and resolved at startup. To test a change, update the secret in Vault and restart the MSR:

```bash
docker compose exec -e VAULT_TOKEN=<Initial Root Token> vault \
  vault kv put webMethods_secrets/default username="Administrator" password="Another-Pass-456"

docker compose restart msr
```

Now log in with `Another-Pass-456`.

### 6. Troubleshooting

| Symptom | What to check |
|---|---|
| `msr` container does not start | `docker compose logs vault-init`. The MSR starts only after `vault-init` has completed successfully. |
| Image pull fails (`unauthorized`) | `docker login ibmwebmethods.azurecr.io` and the value of `MSR_IMAGE`. |
| TLS or certificate errors in the MSR log | The certificate must contain the host name `vault`. Remove `certs/` and the volumes (`docker compose down -v`) to regenerate it. |
| Vault is sealed after a restart | Run `docker compose up -d vault-init`. The script unseals Vault and creates a new token. Then run `docker compose restart msr`. |
| `permission denied` in Vault or the MSR log | The token has expired (24h, maximum 72h) or the policy does not match. Run `docker compose up -d vault-init` and `docker compose restart msr` to create a new token. |

### 7. Stop and clean up

```bash
# Stop, keep Vault data
docker compose down

# Stop and remove all data (Vault storage, unseal key, token)
docker compose down -v
rm -rf certs
```
