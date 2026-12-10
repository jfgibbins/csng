#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="531"
var_net="10.0.5.31/8"

# Service accounts
create_service_account autobrr 1231 "Autobrr service account"

# Bind mounts
create_bind_mount autobrr \
	guest config /var/lib/autobrr

function update_script() { :; }

cs_script_footer
