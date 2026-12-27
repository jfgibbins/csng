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
var_dump
app_config_deploy
app_systemd_deploy

app_load haproxy install config init

motd_ssh
customize
cleanup_lxc

msg_separator
msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "HAProxy Openmanager" "http://10.0.7.10:8080/"
msg_url "🌐" "HAProxy Stats" "http://${LOCAL_IP}:8404/stats"