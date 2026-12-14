# For ucm-intermediate (running 24/7), any ACME issuance, renewal, CRL update, or HSM health check resets the lease_seconds timer—so with lease_seconds = 31536000 (or 315360000), it won't expire in normal operation.

# One thing to keep in mind when both ucm-root and ucm-intermediate talk to pkcs11-proxy-ng on VM 490:

# Keep max_contexts = 16 (not 1) in /etc/pkcs11-proxy-ng/proxy.toml so ucm-intermediate holding an open context doesn't block ucm-root during signing ceremonies.
# Remember pkcs11-proxy-ng proxies a single physical Pico-HSM without multi-tenant key isolation, so use distinct key labels/IDs (and distinct mTLS client certs if you later enable [auth.policy]) for Root vs. Intermediate.
