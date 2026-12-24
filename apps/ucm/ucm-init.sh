#!/usr/bin/env bash
# Initialize the PicoHSM provider and synchronize its keys into UCM instances.
set -euo pipefail

# ==============================================================================
# region DEFAULT CONFIGURATION
# ==============================================================================

: "${UCM_URL:=}"
: "${CSNG_ADMIN_USERNAME:=admin}"
: "${CSNG_ADMIN_LONG_PASSWORD:=}"
: "${HSM_USER_PIN:=}"
: "${PKCS11_PROXY_SOCKET:=tcp://127.0.0.1:2345}"

# endregion
# ==============================================================================

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
LIB_DIR="$(cd -- "$SCRIPT_DIR/../lib" && pwd)"

# shellcheck source=../lib/http.lib
source "$LIB_DIR/http.lib"
# shellcheck source=../lib/ucm.lib
source "$LIB_DIR/ucm.lib"

if [[ -f /etc/ucm/ucm.env ]]; then
	set -a
	source /etc/ucm/ucm.env
	set +a
fi

UCM_URLS=("$@")
if (("${#UCM_URLS[@]}" == 0)) && [[ -n "${UCM_URL:-}" ]]; then
	UCM_URLS=("$UCM_URL")
fi

(( ${#UCM_URLS[@]} > 0 )) || {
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

command -v jq >/dev/null 2>&1 || {
	msg_error "jq is required for UCM API initialization"
	exit 1
}
command -v pkcs11-tool >/dev/null 2>&1 || {
	msg_error "pkcs11-tool is required to identify the PicoHSM token"
	exit 1
}

PROXY_MODULE="$(dpkg-query -L libpkcs11-proxy0 | awk '/\/libpkcs11-proxy\.so([.][0-9]+)*$/ && !found {print; found=1}')"
[[ -n "$PROXY_MODULE" && -s "$PROXY_MODULE" ]] || {
	msg_error "SUNET PKCS#11 proxy module was not found"
	exit 1
}

TOKEN_INFO="$(pkcs11-tool --module "$PROXY_MODULE" --list-token-slots 2>/dev/null)"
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

	msg_ok "UCM PicoHSM initialization completed for $UCM_URL"
done
