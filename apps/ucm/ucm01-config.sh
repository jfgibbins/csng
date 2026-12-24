#!/usr/bin/env bash
# ucm01 root CA configuration. Values here are the instance-specific inputs.

UCM_ROOT_CA_R1_COMMON_NAME="Root CA R1"
UCM_ROOT_CA_R1_KEY_LABEL="ca-root-signing-key-r1"
UCM_ROOT_CA_R1_VALIDITY_YEARS=10

UCM_ROOT_CA_R2_COMMON_NAME="Root CA R2"
UCM_ROOT_CA_R2_KEY_LABEL="ca-root-signing-key-r2"
UCM_ROOT_CA_R2_VALIDITY_YEARS=10

UCM_CA_ORGANIZATION="${UCM_CA_ORGANIZATION:-}"
UCM_CA_COUNTRY="${UCM_CA_COUNTRY:-US}"
UCM_CA_STATE="${UCM_CA_STATE:-}"
UCM_CA_LOCALITY="${UCM_CA_LOCALITY:-}"

ucm01_config() {
	local base_url="$1" cookie_jar="$2" provider_id="$3"

	ucm_root_ca_ensure "$base_url" "$cookie_jar" "$provider_id" \
		"$UCM_ROOT_CA_R1_COMMON_NAME" "$UCM_ROOT_CA_R1_KEY_LABEL" \
		"$UCM_ROOT_CA_R1_VALIDITY_YEARS" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY" || return 1

	ucm_root_ca_ensure "$base_url" "$cookie_jar" "$provider_id" \
		"$UCM_ROOT_CA_R2_COMMON_NAME" "$UCM_ROOT_CA_R2_KEY_LABEL" \
		"$UCM_ROOT_CA_R2_VALIDITY_YEARS" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY"
}
