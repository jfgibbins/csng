#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.

UCM_ROOT_CA_ARGS=(
	"Greywolfe Root CA R1" "Greywolfe Root CA R1" false "EC-P521" 30
	"Greywolfe Root CA R2" "Greywolfe Root CA R2" false "EC-P521" 30
)

UCM_CA_ORGANIZATION="${UCM_CA_ORGANIZATION:-}"
UCM_CA_COUNTRY="${UCM_CA_COUNTRY:-US}"
UCM_CA_STATE="${UCM_CA_STATE:-}"
UCM_CA_LOCALITY="${UCM_CA_LOCALITY:-}"

UCM_ROOT_CA_CRL_VALIDITY_DAYS="${UCM_ROOT_CA_CRL_VALIDITY_DAYS:-7}"
UCM_ROOT_CA_CRL_PUBLISH_INTERVAL_HOURS="${UCM_ROOT_CA_CRL_PUBLISH_INTERVAL_HOURS:-24}"
UCM_ROOT_CA_CRL_DIGEST="${UCM_ROOT_CA_CRL_DIGEST:-}"
UCM_ROOT_CA_DELTA_CRL_ENABLED="${UCM_ROOT_CA_DELTA_CRL_ENABLED:-true}"
UCM_ROOT_CA_DELTA_CRL_INTERVAL="${UCM_ROOT_CA_DELTA_CRL_INTERVAL:-4}"
UCM_OCSP_RESPONSE_VALIDITY_HOURS="${UCM_OCSP_RESPONSE_VALIDITY_HOURS:-24}"

# Optional additional protocol URLs. Empty arrays let UCM use its configured
# Protocol Base URL to generate the primary URL.
UCM_ROOT_CA_CDP_URLS=("${UCM_ROOT_CA_CDP_URLS[@]}")
UCM_ROOT_CA_OCSP_URLS=("${UCM_ROOT_CA_OCSP_URLS[@]}")
UCM_ROOT_CA_AIA_URLS=("${UCM_ROOT_CA_AIA_URLS[@]}")

ucm_ocsp_configure "$UCM_URL" "$COOKIE_JAR" "$UCM_OCSP_RESPONSE_VALIDITY_HOURS" || return 1

for ((i = 0; i < ${#UCM_ROOT_CA_ARGS[@]}; i += 5)); do
	ucm_root_ca_ensure "$UCM_URL" "$COOKIE_JAR" "$UCM_HSM_PROVIDER_ID" \
		"${UCM_ROOT_CA_ARGS[i]}" "${UCM_ROOT_CA_ARGS[i + 1]}" \
		"${UCM_ROOT_CA_ARGS[i + 2]}" "${UCM_ROOT_CA_ARGS[i + 3]}" \
		"${UCM_ROOT_CA_ARGS[i + 4]}" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY" || return 1
	ca_id="$UCM_CA_ID"

	cdp_urls_json="$(printf '%s\n' "${UCM_ROOT_CA_CDP_URLS[@]}" | jq -Rsc 'split("\n") | map(select(length > 0))')"
	ocsp_urls_json="$(printf '%s\n' "${UCM_ROOT_CA_OCSP_URLS[@]}" | jq -Rsc 'split("\n") | map(select(length > 0))')"
	aia_urls_json="$(printf '%s\n' "${UCM_ROOT_CA_AIA_URLS[@]}" | jq -Rsc 'split("\n") | map(select(length > 0))')"

	ucm_ca_cdp_configure "$UCM_URL" "$COOKIE_JAR" "$ca_id" "$cdp_urls_json" || return 1
	ucm_ca_crl_configure "$UCM_URL" "$COOKIE_JAR" "$ca_id" \
		"$UCM_ROOT_CA_CRL_VALIDITY_DAYS" "$UCM_ROOT_CA_CRL_PUBLISH_INTERVAL_HOURS" \
		"$UCM_ROOT_CA_CRL_DIGEST" "$UCM_ROOT_CA_DELTA_CRL_ENABLED" \
		"$UCM_ROOT_CA_DELTA_CRL_INTERVAL" || return 1
	ucm_ca_crl_publish "$UCM_URL" "$COOKIE_JAR" "$ca_id" || return 1

	ucm_ca_ocsp_configure "$UCM_URL" "$COOKIE_JAR" "$ca_id" "$ocsp_urls_json" || return 1
	ucm_ca_aia_configure "$UCM_URL" "$COOKIE_JAR" "$ca_id" "$aia_urls_json" || return 1
done
