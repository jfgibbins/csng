#!/usr/bin/env bash
# Initialize the PicoHSM provider and synchronize its keys into UCM instances.
set -euo pipefail


if [[ -f /etc/ucm/ucm.env ]]; then
	set -a
	source /etc/ucm/ucm.env
	set +a
fi

# ==============================================================================
# region DEFAULT CONFIGURATION
# ==============================================================================

: "${UCM_URL:="https://${app}.greywolfe.gw"}"
HTTP_TLS_MODE=insecure

# endregion
# ==============================================================================

UCM_URLS=("$@")
if (("${#UCM_URLS[@]}" == 0)) && [[ -n "${UCM_URL:-}" ]]; then
	UCM_URLS=("$UCM_URL")
fi

((${#UCM_URLS[@]} > 0)) || {
	msg_error "Usage: $0 https://ucm-instance [https://another-ucm-instance ...]"
	exit 2
}
[[ -n "${CSNG_ADMIN_LONG_PASSWORD:-}" ]] || {
	msg_error "CSNG_ADMIN_LONG_PASSWORD is not set"
	exit 1
}
[[ -n "${HSM_USER_PIN:-}" ]] || {
	msg_error "HSM_USER_PIN is not set"
	exit 1
}

command -v jq > /dev/null 2>&1 || {
	msg_error "jq is required for UCM API initialization"
	exit 1
}
command -v pkcs11-tool > /dev/null 2>&1 || {
	msg_error "pkcs11-tool is required to identify the PicoHSM token"
	exit 1
}

PROXY_MODULE="$(dpkg-query -L libpkcs11-proxy0 | awk '/\/libpkcs11-proxy\.so([.][0-9]+)*$/ && !found {print; found=1}')"
[[ -n "$PROXY_MODULE" && -s "$PROXY_MODULE" ]] || {
	msg_error "SUNET PKCS#11 proxy module was not found"
	exit 1
}

TOKEN_INFO="$(pkcs11-tool --module "$PROXY_MODULE" --list-token-slots 2> /dev/null)"
TOKEN_LABEL="$(awk 'BEGIN{IGNORECASE=1} /^[[:space:]]*token label[[:space:]]*:/ {sub(/^[^:]*:[[:space:]]*/, ""); print; exit}' <<< "$TOKEN_INFO")"
[[ -n "$TOKEN_LABEL" ]] || {
	msg_error "Could not read the PicoHSM token label through the PKCS#11 proxy"
	exit 1
}

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

for UCM_URL in "${UCM_URLS[@]}"; do
	INSTANCE_DIR="$WORK_DIR/$(printf '%s' "$UCM_URL" | tr -c '[:alnum:]' '_')"
	mkdir -m 0700 "$INSTANCE_DIR"
	COOKIE_JAR="$INSTANCE_DIR/cookies"
	LOGIN_RESPONSE="$INSTANCE_DIR/login.json"
	: > "$COOKIE_JAR"
	chmod 0600 "$COOKIE_JAR"

	msg_info "Authenticating to UCM at $UCM_URL"
	ucm_api_login "$UCM_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD" "$COOKIE_JAR" "$LOGIN_RESPONSE"

	msg_info "Configuring PicoHSM provider and synchronizing token keys"
	ucm_picohsm_provider_init "$UCM_URL" "$COOKIE_JAR" "$PROXY_MODULE" "$TOKEN_LABEL" "$HSM_USER_PIN"

	config_file="/root/ucm/${app}-config.sh"
	config_function="${app}_config"
	if [[ -f "$config_file" ]]; then
		source "$config_file"
		if declare -F "$config_function" >/dev/null; then
			msg_info "Applying ${app} instance configuration"
			"$config_function" "$UCM_URL" "$COOKIE_JAR" "$UCM_PICOHSM_PROVIDER_ID"
		else
			msg_error "UCM configuration function not found: $config_function"
			return 1
		fi
	else
		msg_info "No instance-specific configuration found for $app; common UCM initialization is complete"
	fi

	msg_ok "UCM PicoHSM initialization completed for $UCM_URL"
done
