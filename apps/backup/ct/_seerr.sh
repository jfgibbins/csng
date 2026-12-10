#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag htpc-1a-request
ct_resources 2 4 8
var_ctid="510"
var_net="10.0.5.10/8"

# Service accounts
create_service_account seerr 1205 "Seerr media request service"

create_bind_mount seerr \
	guest config /etc/seerr \
	storage data /opt/seerr/config

function update_script() { :; }

cs_script_footer
