#!/usr/bin/env bash
cs_script_header

# Container
ct_id 1000
ct_os ubuntu gold
ct_tag bootstrap dev
ct_resources 4 8 32
ct_network 10.0.0.10/8 10.0.0.1
ct_storage perf-lxc

# Admin account
create_admin_account jfgibbins 1000 "Administrator user account"
create_service_account vscode 1010 "vscode account"

# Bind mounts
# create_bind_mount vscode \
# 	perf code /home/jfgibbins/.vscode-server \
# 	perf csng /home/jfgibbins/csng \
# 	perf cs /home/jfgibbins/cs \
# 	perf csng/secret /home/jfgibbins/csng/secret

add_bind_mount \
	/prox/perf/appdata/vscode/vscode/code /home/jfgibbins/.vscode-server rw \
	/prox/perf/appdata/vscode/vscode/csng /home/jfgibbins/csng rw \
	/prox/perf/appdata/vscode/vscode/cs /home/jfgibbins/cs rw \
	/prox/perf/appdata/vscode/vscode/csng/secret /home/jfgibbins/csng/secret rw

cs_script_footer
