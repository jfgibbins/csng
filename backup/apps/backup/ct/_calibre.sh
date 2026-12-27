#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-3b-mediaserver
ct_resources 2 4 8
var_ctid="582"
var_net="10.0.5.82/8"

# Service accounts
create_service_account calibre 1282 "Calibre content server"

# Bind mounts
create_bind_mount calibre \
	guest config /etc/calibre \
	storage data /library

function update_script() { :; }

cs_script_footer
