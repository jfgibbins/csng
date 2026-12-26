#!/usr/bin/env bash
cs_script_header

# Container
ct_id 1000
ct_os ubuntu gold
ct_tag bootstrap dev
ct_resources 4 8 32
ct_network 10.0.0.10/8 10.0.0.1
ct_storage perf-lxc

<<<<<<< HEAD
# Create admin user
create_admin_account jfgibbins 1000 "Administrator user account"

# Service accounts
create_service_account vscode 1010 "vscode"

=======
# Admin account
create_admin_account jfgibbins 1000 "Administrator user account"

>>>>>>> 631826aba4177d86165a0ef1ed5859c191bd2545
# Bind mounts
create_bind_mount vscode \
	perf code /home/jfgibbins/.vscode-server \
	perf csng /home/jfgibbins/csng \
	perf cs

cs_script_footer
