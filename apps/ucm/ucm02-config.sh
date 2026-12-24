#!/usr/bin/env bash
# ucm02 intermediate CA configuration. Values here are instance-specific inputs.

UCM_INTERMEDIATE_CA_COMMON_NAME="Greywolfe Intermediate CA U1"
UCM_INTERMEDIATE_HSM_KEY_LABEL="ca-intermediate-signing-key-u1"
UCM_INTERMEDIATE_HSM_KEY_ALGORITHM="EC-P521"
UCM_INTERMEDIATE_CREATE_HSM_KEY=true

UCM_INTERMEDIATE_ORGANIZATION="${UCM_INTERMEDIATE_ORGANIZATION:-}"
UCM_INTERMEDIATE_COUNTRY="${UCM_INTERMEDIATE_COUNTRY:-US}"
UCM_INTERMEDIATE_STATE="${UCM_INTERMEDIATE_STATE:-}"
UCM_INTERMEDIATE_LOCALITY="${UCM_INTERMEDIATE_LOCALITY:-}"
UCM_INTERMEDIATE_CSR_FILE="/root/ucm/requests/ucm02-intermediate.csr.pem"

ucm02_config() {
	local base_url="$1" cookie_jar="$2" provider_id="$3"
	local hsm_key_id ca_detail csr

	if ucm_hsm_key_find "$base_url" "$cookie_jar" "$provider_id" \
		"$UCM_INTERMEDIATE_HSM_KEY_LABEL"; then
		hsm_key_id="$UCM_HSM_KEY_ID"
	elif [[ "$UCM_INTERMEDIATE_CREATE_HSM_KEY" == true ]]; then
		ucm_hsm_key_create "$base_url" "$cookie_jar" "$provider_id" \
			"$UCM_INTERMEDIATE_HSM_KEY_LABEL" "$UCM_INTERMEDIATE_HSM_KEY_ALGORITHM" || return 1
		hsm_key_id="$UCM_HSM_KEY_ID"
	else
		return 1
	fi

	ucm_ca_find "$base_url" "$cookie_jar" "$UCM_INTERMEDIATE_CA_COMMON_NAME" external || return 1
	if [[ -z "$UCM_CA_ID" ]]; then
		ucm_ca_create_external "$base_url" "$cookie_jar" \
			"$UCM_INTERMEDIATE_CA_COMMON_NAME" "$hsm_key_id" \
			"$UCM_INTERMEDIATE_ORGANIZATION" "$UCM_INTERMEDIATE_COUNTRY" \
			"$UCM_INTERMEDIATE_STATE" "$UCM_INTERMEDIATE_LOCALITY" || return 1
	else
		msg_info "Found existing external CA request: $UCM_INTERMEDIATE_CA_COMMON_NAME (ID $UCM_CA_ID)"
	fi

	ca_detail="$(ucm_ca_get "$base_url" "$cookie_jar" "$UCM_CA_ID")" || return 1
	jq -e --arg cn "$UCM_INTERMEDIATE_CA_COMMON_NAME" --argjson key_id "$hsm_key_id" \
		'.data.type == "external" and .data.common_name == $cn and .data.uses_hsm == true and .data.hsm_key_id == $key_id' \
		<<< "$ca_detail" >/dev/null || {
		msg_error "Intermediate CA verification failed for '$UCM_INTERMEDIATE_CA_COMMON_NAME' (ID $UCM_CA_ID)"
		return 1
	}

	if ! jq -e '.data.pending == true' <<< "$ca_detail" >/dev/null; then
		msg_info "Intermediate CA already has its certificate installed; no outstanding CSR to export"
		return 0
	fi

	csr="$(ucm_ca_get_csr "$base_url" "$cookie_jar" "$UCM_CA_ID")" || return 1
	[[ "$csr" == *"BEGIN CERTIFICATE REQUEST"* ]] || {
		msg_error "UCM did not return a PEM CSR for '$UCM_INTERMEDIATE_CA_COMMON_NAME'"
		return 1
	}

	install -d -m 0700 "$(dirname "$UCM_INTERMEDIATE_CSR_FILE")"
	(umask 077; printf '%s\n' "$csr" > "$UCM_INTERMEDIATE_CSR_FILE")
	chmod 0600 "$UCM_INTERMEDIATE_CSR_FILE"
	msg_ok "Intermediate CA CSR prepared: $UCM_INTERMEDIATE_CSR_FILE"
}

ucm02_config "$UCM_URL" "$COOKIE_JAR" "$UCM_PICOHSM_PROVIDER_ID"
