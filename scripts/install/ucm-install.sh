#!/usr/bin/env bash
STUNNEL_ROLE="client"
STUNNEL_PSK_IDENTITY="${app}"
STUNNEL_HOST="picohsm.greywolfe.gw"

cs_container_header

pkcs11_reference
pkcs11_proxy_reference

source /root/ucm/ucm-install.sh
source /root/ucm/ucm-init.sh

config_file="/root/ucm/${app}-config.sh"
config_function="${app}_config"
if [[ -f "$config_file" ]]; then
	source "$config_file"
	if declare -F "$config_function" >/dev/null; then
		msg_info "Applying ${app} instance configuration"
		"$config_function" "$UCM_URL" "$COOKIE_JAR" "$UCM_PICOHSM_PROVIDER_ID"
	else
		msg_error "UCM configuration function not found: $config_function"
		exit 1
	fi
else
	msg_error "Instance configuration file not found: $config_file"
	exit 1
fi

cs_container_footer
