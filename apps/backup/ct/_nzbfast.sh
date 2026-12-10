#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1d-download
ct_resources 2 4 8
var_ctid="542"
var_net="10.0.5.42/8"

# Service account
create_service_account nzbfast 1242 "nzbFast Usenet download service"

# Mounts
create_bind_mount nzbfast \
	guest config /var/lib/nzbfast

create_bind_mount nzbfast \
	storage data /storage/data

function update_script() { :; }

cs_script_footer
