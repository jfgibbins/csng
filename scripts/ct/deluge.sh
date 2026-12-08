#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1d-download
ct_resources 2 4 8
var_ctid="543"
var_net="10.0.5.43/8"

# Service accounts
create_service_account deluge 1243 "Deluge service account"

# Bind mounts
create_bind_mount deluge \
	guest config /var/lib/deluge

create_bind_mount deluge \
	storage data /storage/data

function update_script() { :; }

cs_script_footer
