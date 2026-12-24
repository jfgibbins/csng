#!/usr/bin/env bash
# UCM02 intermediate CA request configuration.

# CA fields, in order: common name, HSM key label, create key, key algorithm.
# Subject fields, in order: organization, country, state, locality.
UCM_INTERMEDIATE_SUBJECT_ARGS=("" "GW" "" "")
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

ucm_external_ca_ensure UCM_INTERMEDIATE_CA "$UCM02_URL" 0 UCM_INTERMEDIATE_SUBJECT_ARGS

ca_detail="$(ucm_ca_get "$UCM02_URL" "$UCM_CA_ID")"
if jq -e '.data.pending == true' <<< "$ca_detail" >/dev/null; then
	csr="$(ucm_ca_get_csr "$UCM02_URL" "$UCM_CA_ID")"
	[[ "$csr" == *"BEGIN CERTIFICATE REQUEST"* ]] || {
		msg_error "UCM did not return a PEM CSR for Greywolfe Intermediate CA U1"
		return
	}

	install -d -m 0700 "$(dirname "$UCM_INTERMEDIATE_CSR_FILE")"
	(umask 077; printf '%s\n' "$csr" > "$UCM_INTERMEDIATE_CSR_FILE")
	chmod 0600 "$UCM_INTERMEDIATE_CSR_FILE"
	msg_ok "Intermediate CA CSR prepared: $UCM_INTERMEDIATE_CSR_FILE"
else
	msg_info "Greywolfe Intermediate CA U1 already has its certificate installed"
fi
