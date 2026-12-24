#!/usr/bin/env bash
STUNNEL_ROLE="client"
STUNNEL_PSK_IDENTITY="${app}"
STUNNEL_HOST="picohsm.greywolfe.gw"
printf '%s\n' "$BOOTSTRAP_PAYLOAD" | nl -ba | sed -n '748,764p'
cs_container_header

pkcs11_reference
pkcs11_proxy_reference

source "/root/ucm/ucm-install.sh"
source "/root/ucm/ucm-init.sh"
source "/root/ucm/${app}-config.sh"

cs_container_footer
