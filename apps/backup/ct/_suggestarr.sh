#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu nodejs
ct_tag htpc-1a-request
ct_resources 2 4 8
var_ctid="512"
var_net="10.0.5.12/8"

# Service accounts
create_service_account suggestarr 1207 "SuggestArr service"

create_bind_mount suggestarr \
	storage data /opt/suggestarr_data

function update_script() { :; }

cs_script_footer
