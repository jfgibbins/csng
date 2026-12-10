#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="539"
var_net="10.0.5.39/8"

# Service account
create_service_account listenarr 1239 "Listenarr service account"

# Bind mounts
create_bind_mount listenarr \
	guest config /opt/listenarr_data

function update_script() { :; }

cs_script_footer
