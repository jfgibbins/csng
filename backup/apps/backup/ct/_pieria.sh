#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu uv
ct_tag htpc-3b-mediaserver
ct_resources 1 4 8
var_ctid="583"
var_net="10.0.5.83/8"

# Service accounts
create_service_account pieria 1283 "Pieria art display service"

# Bind mounts
create_bind_mount pieria \
	storage data /opt/pieria/data

function update_script() { :; }

cs_script_footer
