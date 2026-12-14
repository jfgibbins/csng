#!/usr/bin/env bash
cs_container_header

source "$(dirname -- "${BASH_SOURCE[0]}")/ucm-proxy-ng-common.sh"
ucm_proxy_ng_install "Intermediate CA" "10.0.4.90"

cs_container_footer
