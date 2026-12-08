#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1b-indexer
ct_resources 2 4 8
var_ctid="532"
var_net="10.0.5.32/8"

# Service accounts
create_service_account byparr 1232 "Byparr service account"

# Bind mounts
create_bind_mount byparr \
	guest config /var/lib/byparr

# Bootstrap services

function update_script() { :; }

cs_script_footer
