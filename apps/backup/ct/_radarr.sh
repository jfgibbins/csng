#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="521"
var_net="10.0.5.21/8"

# Service accounts
create_service_account radarr 1208 "Radarr movie management service"

# Mounts
create_bind_mount radarr \
	guest config /var/lib/radarr

function update_script() { :; }

cs_script_footer
