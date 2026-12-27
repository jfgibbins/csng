#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-3c-mediaserver
ct_resources 2 4 8
var_ctid="551"
var_net="10.0.5.51/8"

# Service account
create_service_account ersatztv 1251 "ErsatzTV service account"

# Bind mounts
create_bind_mount ersatztv \
	guest config /var/lib/ersatztv

function update_script() { :; }

cs_script_footer
