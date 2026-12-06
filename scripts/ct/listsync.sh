#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag htpc-1a-request
ct_resources 2 4 8
var_ctid="511"
var_net="10.0.5.11/8"

# Service accounts
create_service_account listsync 1206 "ListSync synchronization service"

create_bind_mount listsync \
	storage data /opt/listsync/data

function update_script() { :; }

cs_script_footer
