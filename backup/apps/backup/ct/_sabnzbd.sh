#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu uv
ct_tag htpc-1d-download
ct_resources 2 4 8
var_ctid="541"
var_net="10.0.5.41/8"

# Service accounts
create_service_account sabnzbd 1241 "SABnzbd download service"

# Mounts
create_bind_mount sabnzbd \
	guest config /var/lib/sabnzbd

function update_script() { :; }

cs_script_footer
