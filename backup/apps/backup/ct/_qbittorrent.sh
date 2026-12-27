#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag htpc-1d-download
ct_resources 2 4 8
var_ctid="544"
var_net="10.0.5.44/8"

# Service accounts
create_service_account qbittorrent 1244 "qBittorrent service account"

# Bind mounts
create_bind_mount qbittorrent \
	guest config /var/lib/qbittorrent

create_bind_mount qbittorrent \
	storage data /storage/data

function update_script() { :; }

cs_script_footer
