#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="535"
var_net="10.0.5.35/8"

# Service accounts
create_service_account prowlarr 1235 "Prowlarr service account"

# Bind mounts
create_bind_mount prowlarr \
	guest config /var/lib/prowlarr

# Bootstrap services

function update_script() { :; }

cs_script_footer
