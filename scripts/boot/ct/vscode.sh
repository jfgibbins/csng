#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag bootstrap dev
ct_resources 4 8 32
var_ctid="1000"
var_net="10.0.0.10/8"
export var_container_storage=perf

# Bind mounts
create_bind_mount vscode \
	perf code /home/jfgibbins/.vscode-server \
	perf csng /home/jfgibbins/csng \
	perf cs /home/jfgibbins/cs

cs_script_footer
