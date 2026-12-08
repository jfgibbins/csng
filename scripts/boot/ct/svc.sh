#!/usr/bin/env bash
cs_script_header

# Container
ct_os ubuntu gold
ct_tag bootstrap service-discovery
ct_resources 2 4 8
var_ctid="692"
var_net="10.0.0.92/8"

# Service accounts
create_service_account consul 1101 "Consul service"
create_service_account openbao 1102 "Openbao service"

# Bind mounts
create_bind_mount consul \
	storage data /opt/consul

create_bind_mount openbao \
	storage config /etc/openbao \
	storage data /opt/openbao \
	storage certmagic /var/lib/openbao/certmagic

# Bootstrap services
cs_bootstrap http {openbao,consul}

cs_script_footer
msg_ok "Completed successfully!"
