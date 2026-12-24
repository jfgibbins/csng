#!/usr/bin/env bash
# UCM02 intermediate CA request and issuance configuration.

UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw"
	"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw"
)

# Primary and alternate issuers for each intermediate.
UCM_INTERMEDIATE_X1_SIGNING_ARGS=("Greywolfe Root CA R1")
UCM_INTERMEDIATE_X1_CROSS_SIGNING_ARGS=("Greywolfe Root CA R2")
UCM_INTERMEDIATE_X2_SIGNING_ARGS=("Greywolfe Root CA R2")
UCM_INTERMEDIATE_X2_CROSS_SIGNING_ARGS=("Greywolfe Root CA R1")

# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

# Greywolfe Intermediate CA X1 — issued by R1, cross-signed by R2.
ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM_URL" 0
ca_id="$UCM_CA_ID"
ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA 0
ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_X1_SIGNING_ARGS 0 "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cross_sign "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_X1_CROSS_SIGNING_ARGS 0 "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA 0

# Greywolfe Intermediate CA X2 — issued by R2, cross-signed by R1.
ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM_URL" 7
ca_id="$UCM_CA_ID"
ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA 7
ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_X2_SIGNING_ARGS 7 "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cross_sign "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_X2_CROSS_SIGNING_ARGS 7 "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA 7
