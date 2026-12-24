#!/usr/bin/env bash
STUNNEL_ROLE="client"
STUNNEL_PSK_IDENTITY="${app}"
STUNNEL_HOST="picohsm.greywolfe.gw"

cs_container_header

pkcs11_reference
pkcs11_proxy_reference

source /root/ucm/ucm-install.sh
source /root/ucm/ucm-init.sh

source "/root/ucm/${app}-config.sh"
"${app}_config" "$UCM_URL" "$COOKIE_JAR" "$UCM_PICOHSM_PROVIDER_ID"

cs_container_footer
