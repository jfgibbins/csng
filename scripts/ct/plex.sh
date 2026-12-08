#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag "htpc-3b-mediaserver"
ct_resources 2 4 32
var_ctid="581"
var_net="10.0.5.81/8"

# Service accounts
create_service_account plex 900 "Plex Media Server"

# Bind mounts
create_bind_mount plex \
	perf data /var/lib/plexmediaserver
add_bind_mount \
	/media /media

function update_script() { :; }

cs_script_footer
