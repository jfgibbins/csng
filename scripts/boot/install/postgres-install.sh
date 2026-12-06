#!/usr/bin/env bash

# ==============================================================================
# CSNG - Service Bootstrap: POSTGRES
# ==============================================================================

cs_container_header

# ------------------------------------------------------------------------------
# PHASE 1 — POSTGRES
# ------------------------------------------------------------------------------

msg_separator "PostgreSQL"
PG_USER="${CSNG_ADMIN_USERNAME}" PG_PASS="${CSNG_ADMIN_PASSWORD}" pg_reference

# ------------------------------------------------------------------------------
# PHASE 2 — POSTGREST
# ------------------------------------------------------------------------------

msg_separator "PostgREST"
PG_REST_DB_NAME="csng" PG_USER="${CSNG_ADMIN_USERNAME}" PG_PASS="${CSNG_ADMIN_PASSWORD}" pg_rest_reference

# ------------------------------------------------------------------------------
# PHASE 3 — PGADMIN4
# ------------------------------------------------------------------------------

msg_separator "PG Admin 4"
PG_USER="${CSNG_ADMIN_USERNAME}" PG_PASS="${CSNG_ADMIN_PASSWORD}" pg_admin4_reference

# ------------------------------------------------------------------------------
# PHASE 4 — SERVICE REGISTRATION
# ------------------------------------------------------------------------------

msg_separator
# _register_consul
# _register_consul
# _register_consul

# ==============================================================================
# FINALIZATION
# ==============================================================================

cs_container_footer
msg_separator
msg_custom "📦" "${GN}" "OpenBao and Consul provisioned successfully!"
# _completion
# _completion
# _completion
