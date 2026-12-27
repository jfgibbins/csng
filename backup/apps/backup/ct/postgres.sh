#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag bootstrap database
ct_resources 4 8 16
var_ctid="691"
var_net="10.0.0.91/8"

# Service accounts
create_service_account postgres 1100 "PostgreSQL sevice account"

# Bind mounts
create_bind_mount postgres \
	storage config /etc/postgresql \
	storage data /var/lib/postgresql \
	storage logs /var/log/postgresql

# Bootstrap services
cs_bootstrap postgres postgrest pgadmin4

cs_script_footer
msg_ok "Completed successfully!"
