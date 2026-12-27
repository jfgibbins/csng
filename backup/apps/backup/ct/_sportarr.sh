#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="524"
var_net="10.0.5.24/8"

# Service accounts
create_service_account sportarr 1224 "Sportarr sports media management service"

# Mounts
create_bind_mount sportarr \
	storage data /opt/sportarr-data

function update_script() { :; }

cs_script_footer
