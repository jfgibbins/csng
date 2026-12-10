#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-3c-mediaserver
ct_resources 2 4 8
var_ctid="552"
var_net="10.0.5.52/8"

# Service account
create_service_account tunarr 1252 "Tunarr service account"

# Bind mounts
create_bind_mount tunarr \
	guest config /var/lib/tunarr

# Bootstrap services

function update_script() { :; }

cs_script_footer
