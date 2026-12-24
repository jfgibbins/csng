#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.
source "$(dirname -- "${BASH_SOURCE[0]}")/ucm-acme-config.sh"

# CA fields: common name, HSM-backed, HSM key label, key algorithm,
# validity years, named URLs, delegated responder name.
UCM_ROOT_CA_R1=(
	"Greywolfe Root CA R1" true "Greywolfe Root CA R1" "EC-P521" 30 true "r1.ocsp.greywolfe.gw"
)
UCM_ROOT_CA_R2=(
	"Greywolfe Root CA R2" true "Greywolfe Root CA R2" "EC-P521" 30 true "r2.ocsp.greywolfe.gw"
)

# Greywolfe Root CA R1.
ucm_root_ca_ensure UCM_ROOT_CA_R1
ca_id="$UCM_CA_ID"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R1

# Greywolfe Root CA R2.
ucm_root_ca_ensure UCM_ROOT_CA_R2
ca_id="$UCM_CA_ID"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R2

# Enroll and bind UCM01's HTTPS certificate through UCM02's ACME server.
ucm_acme_https_certificate_ensure "$UCM_URL" UCM_ACME_CLIENT_UCM01 UCM_ACME_DOMAIN_UCM01
