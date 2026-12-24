#!/usr/bin/env bash
# UCM02 intermediate CA request and issuance configuration.

UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw"
	"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw"
)

UCM_INTERMEDIATE_SIGNING_ARGS=(
	"Greywolfe Root CA R1" 3650 "/root/ucm/requests/ucm02-intermediate-x1.csr.pem"
	"Greywolfe Root CA R2" 3650 "/root/ucm/requests/ucm02-intermediate-x2.csr.pem"
)

# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

for ((i = 0; i < ${#UCM_INTERMEDIATE_CA[@]}; i += 7)); do
	ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM_URL" "$i"
	ca_id="$UCM_CA_ID"

	ucm_ca_csr_prepare "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_SIGNING_ARGS "$i"
	ucm_ca_external_issue "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA UCM_INTERMEDIATE_SIGNING_ARGS "$i" "$UCM_INTERMEDIATE_ISSUER_URL"

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_CA "$i"
done

# X1 is issued by R1 and cross-signed by R2; X2 is issued by R2 and cross-signed by R1.
ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X1" external
ucm_ca_cross_sign "$UCM_URL" "$UCM_CA_ID" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R2"

ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X2" external
ucm_ca_cross_sign "$UCM_URL" "$UCM_CA_ID" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R1"
