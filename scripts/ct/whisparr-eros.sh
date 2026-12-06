#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1c-mediamanager
ct_resources 2 4 8
var_ctid="526"
var_net="10.0.5.26/8"

# Service accounts
create_service_account whisparr-eros 1226 "Whisparr Eros media management service"

# Mounts
create_bind_mount whisparr-eros \
	guest config /var/lib/whisparr-eros

function update_script() { :; }

cs_script_footer
