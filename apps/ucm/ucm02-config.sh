#!/usr/bin/env bash
# UCM02 intermediate CA request and issuance configuration.

UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw"
	"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw"
)

# Primary issuer for each intermediate, in CA definition order.
UCM_INTERMEDIATE_SIGNING_ARGS=(
	"Greywolfe Root CA R1"
	"Greywolfe Root CA R2"
)

# Alternate issuer for each intermediate's cross-certificate.
UCM_INTERMEDIATE_CROSS_SIGNING_ARGS=(
	"Greywolfe Root CA R2"
	"Greywolfe Root CA R1"
)

# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

for ((i = 0; i < ${#UCM_INTERMEDIATE_CA[@]}; i += 7)); do
	ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM_URL" "$i"
	ca_id="$UCM_CA_ID"

	ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA "$i"
	ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_SIGNING_ARGS "$i" "$UCM_INTERMEDIATE_ISSUER_URL"
	ucm_ca_cross_sign "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_CROSS_SIGNING_ARGS "$i" "$UCM_INTERMEDIATE_ISSUER_URL"

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA "$i"
done

