#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.

# Root CA fields, in order: common name, HSM key label, create key,
# key algorithm, validity years, named URLs, delegated OCSP responder name.
UCM_ROOT_CA_ARGS=(
	"Greywolfe Root CA R1" "Greywolfe Root CA R1" false "EC-P521" 30 true "ocsp-r1.greywolfe.gw"
	"Greywolfe Root CA R2" "Greywolfe Root CA R2" false "EC-P521" 30 true "ocsp-r2.greywolfe.gw"
)

# CA subject fields, in order: organization, country, state, locality.
UCM_CA_SUBJECT_ARGS=(
	"${UCM_CA_ORGANIZATION:-}"
	"${UCM_CA_COUNTRY:-GW}"
	"${UCM_CA_STATE:-}"
	"${UCM_CA_LOCALITY:-}"
)

# CRL fields, in order: validity days, publish interval hours, digest,
# delta CRL enabled, delta CRL regeneration interval.
UCM_ROOT_CA_CRL_ARGS=(
	"${UCM_ROOT_CA_CRL_VALIDITY_DAYS:-7}"
	"${UCM_ROOT_CA_CRL_PUBLISH_INTERVAL_HOURS:-24}"
	"${UCM_ROOT_CA_CRL_DIGEST:-}"
	"${UCM_ROOT_CA_DELTA_CRL_ENABLED:-true}"
	"${UCM_ROOT_CA_DELTA_CRL_INTERVAL:-4}"
)

# OCSP fields, in order: response validity hours, responder key type,
# delegated responder certificate validity days.
UCM_OCSP_ARGS=(
	"${UCM_OCSP_RESPONSE_VALIDITY_HOURS:-24}"
	"${UCM_OCSP_RESPONDER_KEY_TYPE:-EC-P521}"
	"${UCM_OCSP_RESPONDER_VALIDITY_DAYS:-365}"
)

# Optional additional protocol URLs. Empty arrays let UCM use its configured
# Protocol Base URL to generate the primary URL.
UCM_ROOT_CA_CDP_URLS=()
UCM_ROOT_CA_OCSP_URLS=()
UCM_ROOT_CA_AIA_URLS=()

ucm_ocsp_configure "$UCM_URL" "${UCM_OCSP_ARGS[0]}"

for ((i = 0; i < ${#UCM_ROOT_CA_ARGS[@]}; i += 7)); do
	ucm_root_ca_ensure "$UCM_URL" "$UCM_HSM_PROVIDER_ID" \
		"${UCM_ROOT_CA_ARGS[i]}" "${UCM_ROOT_CA_ARGS[i + 1]}" \
		"${UCM_ROOT_CA_ARGS[i + 2]}" "${UCM_ROOT_CA_ARGS[i + 3]}" \
		"${UCM_ROOT_CA_ARGS[i + 4]}" "${UCM_CA_SUBJECT_ARGS[0]}" \
		"${UCM_CA_SUBJECT_ARGS[1]}" "${UCM_CA_SUBJECT_ARGS[2]}" \
		"${UCM_CA_SUBJECT_ARGS[3]}" "${UCM_ROOT_CA_ARGS[i + 5]}"
	ca_id="$UCM_CA_ID"

	cdp_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_CDP_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"
	ocsp_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_OCSP_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"
	aia_urls_json="$(printf '%s\\n' "${UCM_ROOT_CA_AIA_URLS[@]}" | jq -Rsc 'split("\\n") | map(select(length > 0))')"

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id" "$cdp_urls_json"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id" \
		"${UCM_ROOT_CA_CRL_ARGS[0]}" "${UCM_ROOT_CA_CRL_ARGS[1]}" \
		"${UCM_ROOT_CA_CRL_ARGS[2]}" "${UCM_ROOT_CA_CRL_ARGS[3]}" \
		"${UCM_ROOT_CA_CRL_ARGS[4]}"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id" "${UCM_ROOT_CA_CRL_ARGS[3]}"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id" "$ocsp_urls_json"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id" "$aia_urls_json"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" \
		"${UCM_ROOT_CA_ARGS[i + 6]}" "${UCM_OCSP_ARGS[1]}" "${UCM_OCSP_ARGS[2]}"
done
