#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu go
ct_tag htpc-1b-indexer
ct_resources 2 4 16
var_ctid="536"
var_net="10.0.5.36/8"

# Service accounts
create_service_account bitmagnet 1236 "bitmagnet service account"

# Bind mounts
create_bind_mount bitmagnet \
	guest config /var/lib/bitmagnet

# Bootstrap services

function update_script() { :; }

cs_script_footer
