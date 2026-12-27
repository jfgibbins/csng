#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag htpc-1b-indexer
ct_resources 4 16 100
var_ctid="537"
var_net="10.0.5.37/8"

# Service accounts
create_service_account nntmux 1237 "NNTmux service account"

# Bind mounts
create_bind_mount nntmux \
	guest config /var/lib/nntmux

# Bootstrap services

function update_script() { :; }

cs_script_footer
