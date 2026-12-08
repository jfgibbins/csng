#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag "htpc-3c-infra"
ct_resources 2 2 8
var_ctid="591"
var_net="10.0.5.91/8"

# Service account
create_service_account homarr 1291 "Homarr service account"

# Bind mounts
create_bind_mount homarr \
	storage config /appdata

function update_script() { :; }

cs_script_footer
