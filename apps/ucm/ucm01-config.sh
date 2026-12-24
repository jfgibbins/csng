#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.

# Root CA fields, in order: common name, HSM key label, create key,
# key algorithm, validity years, named URLs, delegated responder name.
UCM_ROOT_CA=(
	"Greywolfe Root CA R1" "Greywolfe Root CA R1" false "EC-P521" 30 true "ocsp-r1.greywolfe.gw"
	"Greywolfe Root CA R2" "Greywolfe Root CA R2" false "EC-P521" 30 true "ocsp-r2.greywolfe.gw"
)

ucm_ocsp_configure "$UCM_URL"

for ((i = 0; i < ${#UCM_ROOT_CA[@]}; i += 7)); do
	ucm_root_ca_ensure UCM_ROOT_CA "$i"
	ca_id="$UCM_CA_ID"

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" "${UCM_ROOT_CA[i + 6]}"
done
