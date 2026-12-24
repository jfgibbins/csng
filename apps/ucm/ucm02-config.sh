#!/usr/bin/env bash
# UCM02 intermediate CA request configuration.

# CA fields, in order: common name, HSM key label, create key, key algorithm.
UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA U1" "ca-intermediate-signing-key-u1" true "EC-P521"
)
UCM_INTERMEDIATE_CSR_FILE="/root/ucm/requests/ucm02-intermediate.csr.pem"

: "${UCM02_URL:=${UCM_URL:-}}"
: "${UCM02_URL:?UCM02_URL must identify the intermediate CA UCM instance}"

if [[ -z "${UCM_CSRF_TOKENS[$UCM02_URL]:-}" ]]; then
	ucm_api_login "$UCM02_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD"
fi

providers="$(ucm_hsm_providers_list "$UCM02_URL")"
UCM_HSM_PROVIDER_ID="$(jq -r --arg name "$UCM_HSM_PROVIDER_NAME" \
	'first(.data[]? | select(.name == $name and .type == "pkcs11") | .id) // empty' <<< "$providers")"
[[ -n "$UCM_HSM_PROVIDER_ID" ]] || {
	msg_error "PicoHSM provider was not found on UCM02"
	return
}

ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM02_URL"

ucm_ca_csr_prepare "$UCM02_URL" "$UCM_CA_ID" "${UCM_INTERMEDIATE_CA[0]}" "$UCM_INTERMEDIATE_CSR_FILE"
