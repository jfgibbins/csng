#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag htpc-3c-mediaserver
ct_resources 4 8 16
var_ctid="553"
var_net="10.0.5.53/8"

# Service account
create_service_account dispatcharr 1253 "Dispatcharr service account"

# Bind mounts
create_bind_mount dispatcharr \
	guest config /data

# Bootstrap services

function update_script() { :; }

cs_script_footer
