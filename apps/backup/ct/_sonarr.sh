#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="522"
var_net="10.0.5.22/8"

# Service accounts
create_service_account sonarr 1209 "Sonarr TV management service"

# Mounts
create_bind_mount sonarr \
	guest config /var/lib/sonarr

function update_script() { :; }

cs_script_footer
