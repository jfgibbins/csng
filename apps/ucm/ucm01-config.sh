#!/usr/bin/env bash
# ucm01 root CA configuration. Values here are the instance-specific inputs.

UCM_ROOT_CA_ARGS=(
	"Root CA R1" "ca-root-signing-key-r1" false "EC-P521" 10
	"Root CA R2" "ca-root-signing-key-r2" false "EC-P521" 10
)

UCM_CA_ORGANIZATION="${UCM_CA_ORGANIZATION:-}"
UCM_CA_COUNTRY="${UCM_CA_COUNTRY:-US}"
UCM_CA_STATE="${UCM_CA_STATE:-}"
UCM_CA_LOCALITY="${UCM_CA_LOCALITY:-}"

(("${#UCM_ROOT_CA_ARGS[@]} % 5 == 0")) || {
	msg_error "UCM_ROOT_CA_ARGS must contain COMMON_NAME KEY_LABEL CREATE_HSM_KEY KEY_ALGORITHM VALIDITY_YEARS groups"
	return 1
}

for ((i = 0; i < ${#UCM_ROOT_CA_ARGS[@]}; i += 5)); do
	ucm_root_ca_ensure "$UCM_URL" "$COOKIE_JAR" "$UCM_HSM_PROVIDER_ID" \
		"${UCM_ROOT_CA_ARGS[i]}" "${UCM_ROOT_CA_ARGS[i + 1]}" \
		"${UCM_ROOT_CA_ARGS[i + 2]}" "${UCM_ROOT_CA_ARGS[i + 3]}" \
		"${UCM_ROOT_CA_ARGS[i + 4]}" "$UCM_CA_ORGANIZATION" \
		"$UCM_CA_COUNTRY" "$UCM_CA_STATE" "$UCM_CA_LOCALITY" || return 1
done
