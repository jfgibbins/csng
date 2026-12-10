#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="523"
var_net="10.0.5.23/8"

# Service accounts
create_service_account lidarr 1223 "Lidarr music management service"

# Mounts
create_bind_mount lidarr \
	guest config /var/lib/lidarr

function update_script() { :; }

cs_script_footer
