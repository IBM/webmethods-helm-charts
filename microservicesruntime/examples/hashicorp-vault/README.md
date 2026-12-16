# MSR using HashiCorp Vault

This example shows how to use [HashiCorp Vault](https://developer.hashicorp.com/vault) as a secrets provider for the webMethods Microservices Runtime (MSR) **v12.1 or later**. Secrets are not stored in the Helm values, ConfigMaps or Kubernetes secrets of the application. They are retrieved from Vault at runtime by using the `$vault{}` modifier in the `application.properties` file.

Reference documentation: [Storing and retrieving secrets by using HashiCorp Vault](https://www.ibm.com/docs/en/webmethods-integration/wm-microservices-runtime/12.1.0?topic=SSIL0VK_12.1.0/is_administrators_guide/ta-storing_and_retrieving_secrets_by_using_hashicorp_vault.htm) and [Configuration Variables Template Assets](https://www.ibm.com/docs/en/SSIL0VK_12.1.0/microservices_container_guide/re-configuration_variables_assets.html).

To try the `$vault{}` configuration on your laptop first, see the [Docker Compose setup in `local/`](./local/README.md).

## How it works

1. The MSR is configured with one or more **Vault connections** (`vault.<alias>.*` properties). Every connection reads one *secret base path* in Vault.
2. The connection authenticates at Vault with a **token** (`VAULT_TOKEN`) and talks to Vault over HTTPS (`VAULT_ADDR`, `TLS_CERT_FILE`).
3. The token is provided and **renewed automatically** by the [Vault Agent Injector](https://developer.hashicorp.com/vault/docs/deploy/kubernetes/injector): a Vault Agent sidecar logs in with the Kubernetes service account of the MSR pod (Kubernetes auth method), writes the token to `/vault/secrets/token` and renews it before it expires. The Vault role issues a *periodic* token, which has no maximum TTL, so the token read by the MSR stays valid as long as the agent runs.
4. Properties in `application.properties` reference secrets with `$vault{<key>}` or `$vault{<alias>#<key>}`. The MSR resolves them at startup.

```mermaid
flowchart LR
  subgraph Kubernetes
    S2[Secret vault-tls<br/>Vault certificate]
    CM[ConfigMap<br/>application.properties]
    subgraph pod[MSR Pod]
      A[Vault Agent sidecar]
      M[MSR]
      A -- /vault/secrets/token --> M
    end
  end
  V[(HashiCorp Vault<br/>webMethods_secrets/default<br/>webMethods_secrets/database)]
  S2 -- mount /etc/vault/tls --> M
  CM -- mount --> M
  A -- Kubernetes auth, renew token --> V
  M -- HTTPS, token --> V
```

## Prerequisites

- MSR image **v12.1 or later** (the Vault connection type `com.webmethods.is.vault.hashicorp.HashiCorpVaultConnection` is not available in older versions). The example uses `ibmwebmethods.azurecr.io/webmethods-microservicesruntime:12.1` and does not mount a license key, because MSR 12 does not need one (`licenseKeyProvided: false`).
- A running HashiCorp Vault server that is reachable from the Kubernetes cluster over **HTTPS**, and the Vault CLI to prepare it. The Vault server's TLS certificate (PEM) must be available to the MSR.
- The [Vault Agent Injector](https://developer.hashicorp.com/vault/docs/deploy/kubernetes/injector) is installed in the cluster (part of the [Vault Helm chart](https://developer.hashicorp.com/vault/docs/deploy/kubernetes/helm)). It can be configured for an external Vault server (`injector.externalVaultAddr`) or you set the address per pod with the annotation `vault.hashicorp.com/service`.
- Vault is prepared as described below. The configuration in this README is intended to get you started. For production, use a secure, highly available Vault setup as described in the HashiCorp documentation.

### 1. Prepare Vault

The engines, secrets and policy follow the MSR documentation. The authentication differs: the documentation uses the AppRole method with a static token, this example uses the Kubernetes auth method, so that the Vault Agent can obtain and renew the token. The commands assume that you are logged in to Vault with sufficient permissions.

```bash
# Kubernetes authentication: the MSR pod logs in with its service account
vault auth enable kubernetes

# Key-Value (v2) secrets engine. The path is the SECRET_MOUNT_POINT
vault secrets enable -version=2 -path webMethods_secrets kv

# Transit secrets engine. The path is the TRANSIT_MOUNT_POINT
vault secrets enable -path=webMethods_transit transit

# Encryption key in the transit engine. The name is the ENCRYPTION_KEY
vault write -f webMethods_transit/keys/genericCredsEncryptKey
```

Store the secrets in dedicated paths below the mount point. Each path is a *secret base path* (`SECRET_BASE_PATH`) and holds all key-value pairs of one secret:

```bash
vault kv put webMethods_secrets/default  username="Administrator" password="<ADMINISTRATOR_PASSWORD>"
vault kv put webMethods_secrets/database mysql_username="db_admin" mysql_password="S3cur3P@ss!"
```

Create a policy and a Kubernetes auth role for the MSR:

```bash
cat > access-policy.hcl <<'EOF'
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

vault policy write access-policy access-policy.hcl
```

Configure the Kubernetes auth method so that Vault can verify service account tokens. If Vault runs in the same cluster, `vault write auth/kubernetes/config kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443"` is sufficient when run inside the Vault pod. For an external Vault server, provide `kubernetes_host`, `kubernetes_ca_cert` and `token_reviewer_jwt` of the cluster, see the [Kubernetes auth method](https://developer.hashicorp.com/vault/docs/auth/kubernetes) documentation.

```bash
vault write auth/kubernetes/config \
  kubernetes_host="https://<KUBERNETES_API_SERVER>:443" \
  kubernetes_ca_cert=@ca.crt \
  token_reviewer_jwt="<REVIEWER_SERVICE_ACCOUNT_JWT>"
```

Create the role `msr`. It is bound to the service account `msr` in the namespace of the MSR and issues a **periodic token** (`token_period`). A periodic token has no maximum TTL and stays valid as long as it is renewed within the period. The Vault Agent renews it automatically.

```bash
vault write auth/kubernetes/role/msr \
  bound_service_account_names=msr \
  bound_service_account_namespaces=<NAMESPACE> \
  token_policies=access-policy \
  token_period=24h
```

> **Note:** The `default` policy, which Vault attaches to every token, allows the token to renew itself (`auth/token/renew-self`). No additional policy is needed for the renewal.

### 2. Create the Kubernetes secret with the Vault certificate

The public certificate of the Vault HTTPS listener is used by the Vault Agent (annotation `vault.hashicorp.com/tls-secret`) and mounted into the MSR container, where it is referenced with `TLS_CERT_FILE`:

```bash
kubectl create secret generic vault-tls \
  --from-file=vault_cert.pem=./vault_prod_cert.pem
```

No secret for the Vault token is required. The token is created and renewed by the Vault Agent.

## Configure the MSR to connect to Vault

### Vault Agent Injector, service account and certificate mount

The [`values.yaml`](./values.yaml) of this example uses a dedicated service account, annotates the pod for the Vault Agent Injector, passes the Vault address and mounts the certificate secret to `/etc/vault/tls`:

```yaml
serviceAccount:
  create: true
  name: msr                      # bound to the Vault Kubernetes auth role

podAnnotations:
  vault.hashicorp.com/agent-inject: "true"
  vault.hashicorp.com/role: "msr"
  vault.hashicorp.com/agent-inject-token: "true"        # writes the token to /vault/secrets/token
  vault.hashicorp.com/agent-pre-populate: "false"       # sidecar only, no init container
  vault.hashicorp.com/service: "https://vault.example.com:8200"
  vault.hashicorp.com/tls-secret: "vault-tls"           # mounted to /vault/tls in the agent
  vault.hashicorp.com/ca-cert: "/vault/tls/vault_cert.pem"

# Wait until the agent has written the token before the MSR starts
extraCommand: "until [ -s /vault/secrets/token ]; do sleep 1; done"

extraEnvs:
  - name: VAULT_ADDR
    value: "https://vault.example.com:8200"

secretMounts:
  - name: vault-tls
    path: /etc/vault/tls

secretVolumes:
  - name: vault-tls
    secretName: vault-tls
```

Why `agent-pre-populate: "false"`: with the default init container, the injector first fetches a token (init container) and then the sidecar logs in again and obtains a *different* token. The MSR may have read the first token, which nobody renews. Running only the sidecar and waiting for the token file (`extraCommand`) makes sure that the MSR reads the token which the agent renews.

Adjust the Vault address (`vault.hashicorp.com/service` and `VAULT_ADDR`) to your environment. If the injector is already configured with the Vault address, you can omit the annotation `vault.hashicorp.com/service`.

### Vault connections

Vault connections are configured in `application.properties` by using the structured `microservicesruntime.properties` map. The chart flattens it into the `vault.<alias>.<property>` notation.

```yaml
microservicesruntime:
  properties:
    vault:
      connection1:                 # primary connection -> webMethods_secrets/default
        type: com.webmethods.is.vault.hashicorp.HashiCorpVaultConnection
        enabled: true
        primary: true
        secretsCache:
          enabled: true
          maxEntries: 1000
          ttlSeconds: 300
        properties:
          SECRET_MOUNT_POINT: webMethods_secrets
          SECRET_BASE_PATH: default
          TRANSIT_MOUNT_POINT: webMethods_transit
          ENCRYPTION_KEY: genericCredsEncryptKey
          VAULT_ADDR: "$env{VAULT_ADDR}"
          VAULT_TOKEN: '$file{"/vault/secrets/token"}'
          TLS_CERT_FILE: '$file{"/etc/vault/tls/vault_cert.pem"}'
      connection2:                 # non-primary connection -> webMethods_secrets/database
        # same as connection1, with primary: false and SECRET_BASE_PATH: database
```

| Property | Description |
|---|---|
| `type` | Connection implementation, `com.webmethods.is.vault.hashicorp.HashiCorpVaultConnection`. |
| `enabled` | Enables the connection. |
| `primary` | Marks the primary connection. There is one primary connection and any number of non-primary connections. |
| `secretsCache.*` | Caches retrieved secrets (`maxEntries`, `ttlSeconds`) to reduce calls to Vault. |
| `properties.SECRET_MOUNT_POINT` | Mount point of the KV secrets engine. |
| `properties.SECRET_BASE_PATH` | Path below the mount point that holds the key-value pairs of the secret. Create one connection per base path. |
| `properties.TRANSIT_MOUNT_POINT` | Mount point of the transit secrets engine. |
| `properties.ENCRYPTION_KEY` | Name of the transit encryption key. |
| `properties.VAULT_ADDR` | URL of the Vault server (`https://...`). |
| `properties.VAULT_TOKEN` | Access token used by the MSR. Here the token file written and renewed by the Vault Agent, `$file{"/vault/secrets/token"}`. The documentation also shows `$env{VAULT_TOKEN}`. |
| `properties.TLS_CERT_FILE` | Certificate of the Vault HTTPS listener. |

A Vault connection for a user-defined package uses the format `vault.<packageName>.<alias>.<propertyName>=value`.

## Using `$vault{}` in application.properties

| Syntax | Description |
|---|---|
| `$vault{<key>}` | Retrieves `<key>` using the **primary** Vault connection. |
| `$vault{<alias>#<key>}` | Retrieves `<key>` using the **non-primary** connection with the given alias. |

```yaml
microservicesruntime:
  properties:
    user:
      Administrator:
        password: "$vault{password}"                     # primary connection, key "password" in webMethods_secrets/default
    globalvariable:
      dbUsername:
        value: "$vault{connection2#mysql_username}"      # connection2, key "mysql_username" in webMethods_secrets/database
      dbPassword:
        value: "$vault{connection2#mysql_password}"
```

This is rendered into the following lines of `application.properties`:

```properties
user.Administrator.password=$vault{password}
globalvariable.dbUsername.value=$vault{connection2#mysql_username}
globalvariable.dbPassword.value=$vault{connection2#mysql_password}
```

If you prefer the flat notation, you can use `microservicesruntime.propertiesFile.content` instead, with the same property names and values.

## Install

```shell
helm install wm-msr webmethods/microservicesruntime \
  -f values.yaml
```

Install the chart in the namespace that is bound in the Vault role (`bound_service_account_namespaces`). Add your usual settings (for example the image pull secret `regcred`) to the command or to your own values file.

## Verify

- Check that the pod has the container `vault-agent` and that the token file exists: `kubectl exec <pod> -c <msr-container> -- ls -l /vault/secrets/token`.
- Check the MSR log for errors when connecting to Vault (wrong address, certificate or token).
- Open the Integration Server Administrator and verify that the global variables `dbUsername` and `dbPassword` exist.
- Manage secrets in Vault with the built-in public services of the `pub.vault` folder.

## Troubleshooting

| Symptom | Possible cause |
|---|---|
| Secret value is not resolved, `$vault{...}` appears literally | Vault connection is not enabled/primary, or the connection could not be established. |
| TLS or certificate errors | `TLS_CERT_FILE` path does not match the mount path, or the certificate does not match the Vault listener. |
| `permission denied` from Vault | The policy of the Vault role does not cover the secret path (`<mount>/data/<base path>`) or the transit key. |
| Pod has no `vault-agent` container | The Vault Agent Injector is not installed, or the annotation `vault.hashicorp.com/agent-inject` is missing. |
| `vault-agent` log shows `permission denied` on login | The service account name or namespace does not match `bound_service_account_names` / `bound_service_account_namespaces` of the Vault role `msr`, or the Kubernetes auth config of Vault is wrong. |
| MSR pod stays in `ContainerCreating`/starting | The agent could not write the token (see the `vault-agent` log), the MSR waits for `/vault/secrets/token`. |
| Worked at first, fails after some time | The token is not renewed: check the `vault-agent` sidecar and that the role uses `token_period`, not only `token_ttl`/`token_max_ttl`. |
