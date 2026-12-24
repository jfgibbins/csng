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

: "${UCM01_URL:?UCM01_URL must identify the root CA UCM instance}"
: "${UCM02_URL:=${UCM_URL:-}}"
: "${UCM02_URL:?UCM02_URL must identify the intermediate CA UCM instance}"

# Keep both authenticated sessions available throughout this configuration.
if [[ -z "${UCM_CSRF_TOKENS[$UCM01_URL]:-}" ]]; then
	ucm_api_login "$UCM01_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD"
fi
if [[ -z "${UCM_CSRF_TOKENS[$UCM02_URL]:-}" ]]; then
	ucm_api_login "$UCM02_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD"
fi

ucm02_config() {
	local base_url="$1" provider_id="$2"
	local hsm_key_id ca_detail csr

	if ucm_hsm_key_find "$base_url" "$provider_id" \
		"$UCM_INTERMEDIATE_HSM_KEY_LABEL"; then
		hsm_key_id="$UCM_HSM_KEY_ID"
	elif [[ "$UCM_INTERMEDIATE_CREATE_HSM_KEY" == true ]]; then
		if ! ucm_hsm_key_create "$base_url" "$provider_id" \
			"$UCM_INTERMEDIATE_HSM_KEY_LABEL" "$UCM_INTERMEDIATE_HSM_KEY_ALGORITHM"; then
			return 1
		fi
		hsm_key_id="$UCM_HSM_KEY_ID"
	else
		return 1
	fi

	if ! ucm_ca_find "$base_url" "$UCM_INTERMEDIATE_CA_COMMON_NAME" external; then
		return 1
	fi
	if [[ -z "$UCM_CA_ID" ]]; then
		if ! ucm_ca_create_external "$base_url" \
			"$UCM_INTERMEDIATE_CA_COMMON_NAME" "$hsm_key_id" \
			"$UCM_INTERMEDIATE_ORGANIZATION" "$UCM_INTERMEDIATE_COUNTRY" \
			"$UCM_INTERMEDIATE_STATE" "$UCM_INTERMEDIATE_LOCALITY"; then
			return 1
		fi
	else
		msg_info "Found existing external CA request: $UCM_INTERMEDIATE_CA_COMMON_NAME (ID $UCM_CA_ID)"
	fi

	if ! ca_detail="$(ucm_ca_get "$base_url" "$UCM_CA_ID")"; then
		return 1
	fi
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

	if ! csr="$(ucm_ca_get_csr "$base_url" "$UCM_CA_ID")"; then
		return 1
	fi
	[[ "$csr" == *"BEGIN CERTIFICATE REQUEST"* ]] || {
		msg_error "UCM did not return a PEM CSR for '$UCM_INTERMEDIATE_CA_COMMON_NAME'"
		return 1
	}

	install -d -m 0700 "$(dirname "$UCM_INTERMEDIATE_CSR_FILE")"
	(umask 077; printf '%s\n' "$csr" > "$UCM_INTERMEDIATE_CSR_FILE")
	chmod 0600 "$UCM_INTERMEDIATE_CSR_FILE"
	msg_ok "Intermediate CA CSR prepared: $UCM_INTERMEDIATE_CSR_FILE"
}

if ! providers="$(ucm_hsm_providers_list "$UCM02_URL")"; then
	return 1
fi
UCM_HSM_PROVIDER_ID="$(jq -r --arg name "$UCM_HSM_PROVIDER_NAME" \
	'first(.data[]? | select(.name == $name and .type == "pkcs11") | .id) // empty' <<< "$providers")"
[[ -n "$UCM_HSM_PROVIDER_ID" ]] || {
	msg_error "PicoHSM provider was not found on UCM02"
	return 1
}

ucm02_config "$UCM02_URL" "$UCM_HSM_PROVIDER_ID"
