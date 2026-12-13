#!/usr/bin/env bash
cs_container_header

msg_info "Installing UCM"

pkg_install curl ca-certificates python3-venv python3-pip

fetch_and_deploy_gh_release \
	"ucm" \
	"NeySlim/ultimate-ca-manager" \
	"binary"

systemctl enable --now ucm

msg_ok "Installed UCM"

msg_custom "🌐" "${BL}" "Application URL"
msg_url "🔐" "UCM" "https://ucm.greywolfe.org:8443"

msg_custom "👤" "${BL}" "Administrator username"
msg_custom "⚙️" "${GN}" "admin"

UCM_PASSWORD_FILE="/opt/ucm/data/initial-admin-password"

for ((i = 0; i < 10; i++)); do
	[[ -s "$UCM_PASSWORD_FILE" ]] && break
	sleep 1
done

if [[ -s "$UCM_PASSWORD_FILE" ]]; then
	UCM_PASSWORD=$(< "$UCM_PASSWORD_FILE")
	msg_custom "🔑" "${BL}" "Initial administrator password"
	msg_custom "📋" "${GN}" "$UCM_PASSWORD"
else
	msg_error "Timed out waiting for initial administrator password file"
fi

cs_container_footer
