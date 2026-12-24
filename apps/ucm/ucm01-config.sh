#!/usr/bin/env bash
# ucm01 root CA configuration. Values here are the instance-specific inputs.

UCM_ROOT_CA_COMMON_NAMES=(
	"Root CA R1"
	"Root CA R2"
)
UCM_ROOT_CA_KEY_LABELS=(
	"ca-root-signing-key-r1"
	"ca-root-signing-key-r2"
)
UCM_ROOT_CA_CREATE_HSM_KEYS=(
	false
	false
)
UCM_ROOT_CA_HSM_KEY_ALGORITHMS=(
	"EC-P521"
	"EC-P521"
)
UCM_ROOT_CA_VALIDITY_YEARS=(
	10
	10
)

UCM_CA_ORGANIZATION="${UCM_CA_ORGANIZATION:-}"
UCM_CA_COUNTRY="${UCM_CA_COUNTRY:-US}"
UCM_CA_STATE="${UCM_CA_STATE:-}"
UCM_CA_LOCALITY="${UCM_CA_LOCALITY:-}"

for i in "${!UCM_ROOT_CA_COMMON_NAMES[@]}"; do
	ucm_root_ca_ensure "$UCM_URL" "$COOKIE_JAR" "$UCM_HSM_PROVIDER_ID" \
		"${UCM_ROOT_CA_COMMON_NAMES[$i]}" "${UCM_ROOT_CA_KEY_LABELS[$i]}" \
		"${UCM_ROOT_CA_CREATE_HSM_KEYS[$i]}" "${UCM_ROOT_CA_HSM_KEY_ALGORITHMS[$i]}" \
		"${UCM_ROOT_CA_VALIDITY_YEARS[$i]}" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY" || return 1
done
