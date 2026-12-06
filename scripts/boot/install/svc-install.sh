#!/usr/bin/env bash

# ==============================================================================
# CSNG SERVICE CUSTOMIZATION: SVC (OPENBAO + CONSUL)
# ==============================================================================

ORG_DOMAIN="greywolfe"
BACKEND_TLD="svc"
PUBLIC_TLD="gw"

# Service node identities
CONSUL_NODE_NAME="consul-01"
CONSUL_DATACENTER="dc1"
CONSUL_DOMAIN="consul"
CONSUL_ACL_ENABLED=true

# Service node identities
OPENBAO_NODE_NAME="openbao-01"
OPENBAO_DOMAIN="openbao"

# OpenBao intermediate CA identity
OPENBAO_PKI_MOUNT="pki_int"
OPENBAO_INTERMEDIATE_CA_NAME="Greywolfe Intermediate CA O1"
OPENBAO_INTERMEDIATE_CA_COMMON_NAME="Greywolfe Infrastructure Intermediate CA X1"
OPENBAO_INTERMEDIATE_CA_ORGANIZATION="Greywolfe"
OPENBAO_INTERMEDIATE_CA_ORG_UNIT="Infrastructure"
OPENBAO_INTERMEDIATE_CA_COUNTRY="US"

cs_container_header

# ------------------------------------------------------------------------------
# PHASE 1 — OPENBAO
# ------------------------------------------------------------------------------

msg_separator
openbao_reference

# ------------------------------------------------------------------------------
# PHASE 2 — CONSUL
# ------------------------------------------------------------------------------

msg_separator
consul_reference

# ------------------------------------------------------------------------------
# PHASE 3 — SERVICE REGISTRATION
# ------------------------------------------------------------------------------

msg_separator
openbao_register_consul

# ==============================================================================
# FINALIZATION
# ==============================================================================

cs_container_footer
msg_separator
msg_custom "📦" "${GN}" "OpenBao and Consul provisioned successfully!"
openbao_completion
consul_completion
