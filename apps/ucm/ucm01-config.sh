#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.

# Required root CA definitions, in order: common name, HSM key label,
# create key, key algorithm, validity years, named URLs, responder name.
: "${UCM_ROOT_CA_R1_NAME:?Root CA R1 name is required}"
: "${UCM_ROOT_CA_R1_KEY_LABEL:?Root CA R1 HSM key label is required}"
: "${UCM_ROOT_CA_R2_NAME:?Root CA R2 name is required}"
: "${UCM_ROOT_CA_R2_KEY_LABEL:?Root CA R2 HSM key label is required}"

UCM_ROOT_CA_R1_NAME="Greywolfe Root CA R1"
UCM_ROOT_CA_R1_KEY_LABEL="Greywolfe Root CA R1"
UCM_ROOT_CA_R2_NAME="Greywolfe Root CA R2"
UCM_ROOT_CA_R2_KEY_LABEL="Greywolfe Root CA R2"

UCM_ROOT_CA_ARGS=(
	"${UCM_ROOT_CA_R1_NAME}" "${UCM_ROOT_CA_R1_KEY_LABEL}" false "EC-P521" 30 true "ocsp-r1.greywolfe.gw"
	"${UCM_ROOT_CA_R2_NAME}" "${UCM_ROOT_CA_R2_KEY_LABEL}" false "EC-P521" 30 true "ocsp-r2.greywolfe.gw"
)

# Optional additional protocol URLs. Empty arrays use UCM's configured
# Protocol Base URL to generate each primary URL.
UCM_ROOT_CA_CDP_URLS=()
UCM_ROOT_CA_OCSP_URLS=()
UCM_ROOT_CA_AIA_URLS=()

ucm_ocsp_configure "$UCM_URL" "$UCM_OCSP_RESPONSE_VALIDITY_HOURS"

for ((i = 0; i < ${#UCM_ROOT_CA_ARGS[@]}; i += 7)); do
	ucm_root_ca_ensure "$UCM_URL" "$UCM_HSM_PROVIDER_ID" \
		"${UCM_ROOT_CA_ARGS[i]}" "${UCM_ROOT_CA_ARGS[i + 1]}" \
		"${UCM_ROOT_CA_ARGS[i + 2]}" "${UCM_ROOT_CA_ARGS[i + 3]}" \
		"${UCM_ROOT_CA_ARGS[i + 4]}" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY" \
		"${UCM_ROOT_CA_ARGS[i + 5]}"
	ca_id="$UCM_CA_ID"

	cdp_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_CDP_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"
	ocsp_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_OCSP_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"
	aia_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_AIA_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id" "$cdp_urls_json"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id" \
		"$UCM_ROOT_CA_CRL_VALIDITY_DAYS" "$UCM_ROOT_CA_CRL_PUBLISH_INTERVAL_HOURS" \
		"$UCM_ROOT_CA_CRL_DIGEST" "$UCM_ROOT_CA_DELTA_CRL_ENABLED" \
		"$UCM_ROOT_CA_DELTA_CRL_INTERVAL"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id" "$UCM_ROOT_CA_DELTA_CRL_ENABLED"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id" "$ocsp_urls_json"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id" "$aia_urls_json"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" \
		"${UCM_ROOT_CA_ARGS[i + 6]}" "$UCM_OCSP_RESPONDER_KEY_TYPE" \
		"$UCM_OCSP_RESPONDER_VALIDITY_DAYS"
done
