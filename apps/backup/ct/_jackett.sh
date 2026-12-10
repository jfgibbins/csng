#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="533"
var_net="10.0.5.33/8"

# Service accounts
create_service_account jackett 1233 "Jackett service account"

# Bind mounts
create_bind_mount jackett \
	guest config /var/lib/jackett

function update_script() { :; }

cs_script_footer
