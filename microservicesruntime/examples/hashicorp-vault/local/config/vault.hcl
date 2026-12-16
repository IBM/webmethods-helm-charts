# Minimal Vault configuration for local testing only (see docker-compose.yml)
ui            = true
disable_mlock = true
api_addr      = "https://vault:8200"
cluster_addr  = "https://vault:8201"

storage "file" {
  path = "/vault/file"
}

listener "tcp" {
  address       = "0.0.0.0:8200"
  tls_cert_file = "/vault/certs/vault_cert.pem"
  tls_key_file  = "/vault/certs/vault_key.pem"
}
