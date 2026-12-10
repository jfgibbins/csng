#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="534"
var_net="10.0.5.34/8"

# Service accounts
create_service_account nzbhydra2 1234 "NZBHydra2 service account"

# Bind mounts
create_bind_mount nzbhydra2 \
	guest config /var/lib/nzbhydra2

# Bootstrap services

function update_script() { :; }

cs_script_footer
