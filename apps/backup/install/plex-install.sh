#!/usr/bin/env bash
cs_container_header

pkg_install xmlstarlet

msg_info "Preparing Plex Persistent Storage"

# getent group plex > /dev/null || groupadd --system plex

# getent passwd plex > /dev/null ||
# 	useradd --system \
# 		--gid plex \
# 		--home-dir /var/lib/plexmediaserver \
# 		--shell /usr/sbin/nologin \
# 		plex

# install -d \
# 	-o plex -g plex -m 0750 \
# 	/var/lib/plexmediaserver

msg_ok "Prepared Plex Persistent Storage"

msg_info "Setting Up Plex Media Server Repository"
setup_deb822_repo \
	"plexmediaserver" \
	"https://downloads.plex.tv/plex-keys/PlexSign.v2.key" \
	"https://repo.plex.tv/deb/" \
	"public" \
	"main"
msg_ok "Set Up Plex Media Server Repository"

msg_info "Installing Plex Media Server"
$STD apt install -y plexmediaserver
msg_ok "Installed Plex Media Server"

PLEX_USERNAME="jfgibbins@yahoo.com"
PLEX_PASSWORD="Agkeplds2453"
PLEX_2FA_CODE="${PLEX_2FA_CODE:-}"

PLEX_URL="https://plex.tv"
PLEX_CONFIG="/var/lib/plexmediaserver/Library/Application Support/Plex Media Server/Preferences.xml"

PLEX_CLIENT_ID="htpc_automation"
PLEX_PRODUCT="HTPC Automation Stack"
PLEX_VERSION="1.0"
PLEX_PLATFORM="Linux"
PLEX_DEVICE="Linux"

# 1. Authenticate directly with Plex
: "${PLEX_USERNAME:?PLEX_USERNAME must be set}"

if [[ -z "${PLEX_PASSWORD:-}" ]]; then
	read -rsp "Plex password: " PLEX_PASSWORD
	printf '\n'
fi

auth_args=(
	--data-urlencode "login=${PLEX_USERNAME}"
	--data-urlencode "password=${PLEX_PASSWORD}"
	--data-urlencode "rememberMe=true"
)

if [[ -n "$PLEX_2FA_CODE" ]]; then
	auth_args+=(--data-urlencode "verificationCode=${PLEX_2FA_CODE}")
fi

plex_auth="$(
	curl -q -fsS -X POST \
		-H "Accept: application/xml" \
		-H "X-Plex-Product: ${PLEX_PRODUCT}" \
		-H "X-Plex-Version: ${PLEX_VERSION}" \
		-H "X-Plex-Client-Identifier: ${PLEX_CLIENT_ID}" \
		-H "X-Plex-Platform: ${PLEX_PLATFORM}" \
		-H "X-Plex-Device: ${PLEX_DEVICE}" \
		"${auth_args[@]}" \
		"${PLEX_URL}/api/v2/users/signin"
)" || {
	unset PLEX_PASSWORD PLEX_2FA_CODE
	echo "Plex account authentication failed" >&2
	exit 1
}

unset PLEX_PASSWORD PLEX_2FA_CODE auth_args

account_token="$(
	xmlstarlet sel -t -v 'string(/*/@authToken)' <<< "$plex_auth"
)"

unset plex_auth

[[ -n "$account_token" ]] || {
	echo "Plex account authentication returned no token" >&2
	exit 1
}

# 2. Obtain a server claim token
claim_response="$(
	curl -q -fsS \
		-H "X-Plex-Token: ${account_token}" \
		-H "X-Plex-Product: ${PLEX_PRODUCT}" \
		-H "X-Plex-Client-Identifier: ${PLEX_CLIENT_ID}" \
		"https://plex.tv/api/claim/token.json"
)" || exit 1

claim_token="$(jq -er '.token' <<< "$claim_response")" || exit 1

unset account_token claim_response

# 3. Read the actual Plex server identifier
plex_server_id="$(
	xmlstarlet sel -t \
		-v 'string(/Preferences/@ProcessedMachineIdentifier)' \
		"$PLEX_CONFIG"
)"

[[ -n "$plex_server_id" ]] || {
	echo "Plex ProcessedMachineIdentifier not found" >&2
	exit 1
}

# 4. Exchange the claim token for the server token
claim_response="$(
	curl -q -fsS -X POST \
		-H "X-Plex-Client-Identifier: ${plex_server_id}" \
		-H "X-Plex-Product: Plex Media Server" \
		-H "X-Plex-Version: 1.1" \
		-H "X-Plex-Provides: server" \
		-H "X-Plex-Platform: Linux" \
		-H "X-Plex-Platform-Version: 1.0" \
		-H "X-Plex-Device-Name: PlexMediaServer" \
		-H "X-Plex-Device: Linux" \
		--get \
		--data-urlencode "token=${claim_token}" \
		"https://api.plex.tv/api/claim/exchange"
)" || exit 1

unset claim_token plex_server_id

plex_token="$(
	xmlstarlet sel -t \
		-v 'string(//authentication-token)' \
		<<< "$claim_response"
)"

unset claim_response

[[ -n "$plex_token" ]] || {
	echo "Plex claim exchange returned no server token" >&2
	exit 1
}

# 5. Persist the server token
systemctl stop plexmediaserver

if xmlstarlet sel -t \
	-v 'count(/Preferences/@PlexOnlineToken)' \
	"$PLEX_CONFIG" | grep -q '^0$'; then

	xmlstarlet ed --inplace \
		-i '/Preferences' -t attr \
		-n PlexOnlineToken -v "$plex_token" \
		"$PLEX_CONFIG"
else
	xmlstarlet ed --inplace \
		-u '/Preferences/@PlexOnlineToken' \
		-v "$plex_token" \
		"$PLEX_CONFIG"
fi

unset plex_token

# 6. Start and verify
systemctl start plexmediaserver

plex_token="$(
	xmlstarlet sel -t \
		-v 'string(/Preferences/@PlexOnlineToken)' \
		"$PLEX_CONFIG"
)"

[[ -n "$plex_token" ]] || {
	echo "Plex server authentication could not be verified" >&2
	exit 1
}

unset plex_token

echo "Plex server claimed successfully"

cs_container_footer

echo -e "${CREATING}${GN}${app} setup has been successfully initialized!${CL}"
echo -e "${INFO}${YW}Access it using the following URL:${CL}"
echo -e "${GATEWAY}${BGN}http://${LOCAL_IP}:32400/web${CL}"
