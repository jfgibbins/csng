#!/usr/bin/env bash
source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/lxc/platform.func")

color
verb_ip6
catch_errors
setting_up_container
network_check
update_os

export PATH="/root/cs/bin:$PATH"
source /root/cs/lib/pve.lib

container_load "${app}"
apps_load
users_load
pve_account_create

export CS_DOLLAR='$'

app_config_deploy
app_systemd_deploy

app_load haproxy-openmanage install config init

motd_ssh
customize
cleanup_lxc

msg_separator
msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "OpenManager" "http://${LOCAL_IP}:8080"