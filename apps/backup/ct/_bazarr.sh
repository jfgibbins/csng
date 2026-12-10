#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-2c-postprocess
ct_resources 2 4 8
var_ctid="538"
var_net="10.0.5.38/8"

# Service account
create_service_account bazarr 1238 "Bazarr service account"

# Bind mounts
create_bind_mount bazarr \
	guest config /var/lib/bazarr

# Bootstrap services

function update_script() { :; }

cs_script_footer
