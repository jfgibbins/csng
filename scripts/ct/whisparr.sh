#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="525"
var_net="10.0.5.25/8"

# Service accounts
create_service_account whisparr 1225 "Whisparr v2 media management service"

# Mounts
create_bind_mount whisparr \
	guest config /var/lib/whisparr

function update_script() { :; }

cs_script_footer
