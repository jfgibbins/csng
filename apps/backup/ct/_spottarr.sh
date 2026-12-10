#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu dotnet
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="513"
var_net="10.0.5.13/8"

# Service accounts
create_service_account spottarr 1613 "Spottarr indexer service"

# Bind mounts
create_bind_mount spottarr \
	guest config /etc/spottarr \
	storage data /data

function update_script() { :; }

cs_script_footer
