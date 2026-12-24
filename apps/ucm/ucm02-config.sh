#!/usr/bin/env bash
# UCM02 intermediate CA request and issuance configuration.
source "$(dirname -- "${BASH_SOURCE[0]}")/ucm-acme-config.sh"

# CA fields: common name, HSM-backed, HSM key label, key algorithm,
# validity years, named URLs, delegated responder name.
UCM_INTERMEDIATE_X1=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw"
)
UCM_INTERMEDIATE_X2=(
	"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw"
)

# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

# Import UCM01's public root certificates into UCM02.
ucm_ca_import_from_instance "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R1"
ucm_ca_import_from_instance "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R2"

# Greywolfe Intermediate CA X1 — issued by R1, cross-signed by R2.
ucm_ca_ensure UCM_INTERMEDIATE_X1 "$UCM_URL"
ca_id="$UCM_CA_ID"
ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1
ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cross_sign "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1

# Greywolfe Intermediate CA X2 — issued by R2, cross-signed by R1.
ucm_ca_ensure UCM_INTERMEDIATE_X2 "$UCM_URL"
ca_id="$UCM_CA_ID"
ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2
ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cross_sign "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2

# Configure UCM02's local ACME server after its issuing intermediates exist.
ucm_acme_server_ensure "$UCM_URL" UCM_ACME_SERVER
ucm_acme_local_domain_ensure "$UCM_URL" UCM_ACME_DOMAIN_UCM01
ucm_acme_local_domain_ensure "$UCM_URL" UCM_ACME_DOMAIN_UCM02

# UCM02 is also an ACME client and obtains its own HTTPS certificate.
ucm_acme_https_certificate_ensure "$UCM_URL" UCM_ACME_CLIENT_UCM02 UCM_ACME_DOMAIN_UCM02
