#!/usr/bin/env bash
STUNNEL_ROLE="client"
STUNNEL_PSK_IDENTITY="ucm-root"
STUNNEL_HOST="picohsm.greywolfe.gw"

cs_container_header

stunnel_reference

source /root/ucm/ucm-install.sh

cs_container_footer
