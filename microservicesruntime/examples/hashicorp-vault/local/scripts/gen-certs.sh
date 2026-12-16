#!/bin/sh
# Generates a self-signed certificate for the Vault HTTPS listener (local testing only).
set -eu

if [ -f /certs/vault_cert.pem ] && [ -f /certs/vault_key.pem ]; then
  echo "Certificate already exists, skipping."
else
  openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
    -keyout /certs/vault_key.pem \
    -out /certs/vault_cert.pem \
    -subj "/CN=vault" \
    -addext "subjectAltName=DNS:vault,DNS:localhost,IP:127.0.0.1"

  # The Vault process runs as a non-root user inside its container
  chmod 644 /certs/vault_cert.pem /certs/vault_key.pem
  echo "Created /certs/vault_cert.pem and /certs/vault_key.pem"
fi

# Public certificate only, for the MSR (TLS_CERT_FILE)
cp /certs/vault_cert.pem /ca/vault_cert.pem
chmod 644 /ca/vault_cert.pem
