#!/usr/bin/env bash

: "${HAPROXY_OPENMANAGE_DB_USER:?Missing database user}"
: "${HAPROXY_OPENMANAGE_DB_PASSWORD:?Missing database password}"
: "${HAPROXY_OPENMANAGE_DB_NAME:?Missing database name}"

msg_info "Configuring PostgreSQL shared memory"

pg_conftool 18 main set dynamic_shared_memory_type mmap || {
    msg_error "Failed to configure PostgreSQL shared memory"
    exit 1
}

msg_ok "PostgreSQL shared memory configured"

msg_info "Starting PostgreSQL with configured shared memory"

systemctl enable postgresql || {
    msg_error "Failed to enable PostgreSQL"
    exit 1
}

if pg_ctlcluster 18 main status >/dev/null 2>&1; then
    pg_ctlcluster 18 main restart || {
        msg_error "Failed to restart PostgreSQL"
        exit 1
    }
else
    pg_ctlcluster 18 main start || {
        msg_error "Failed to start PostgreSQL"
        exit 1
    }
fi

SHARED_MEMORY_TYPE="$(runuser -u postgres -- psql -tAc \
    "SHOW dynamic_shared_memory_type")" || {
    msg_error "Failed to query PostgreSQL shared memory setting"
    exit 1
}

if [[ "$SHARED_MEMORY_TYPE" != "mmap" ]]; then
    msg_error "PostgreSQL shared memory setting is incorrect: ${SHARED_MEMORY_TYPE}"
    exit 1
fi

msg_ok "PostgreSQL shared memory configured and verified"

msg_info "Starting Redis"

systemctl enable --now redis-server || {
    msg_error "Failed to start Redis"
    exit 1
}

msg_ok "Redis started"

msg_info "Configuring PostgreSQL role and database"

runuser -u postgres -- psql \
    -d postgres \
    -v ON_ERROR_STOP=1 \
    -v db_user="$HAPROXY_OPENMANAGE_DB_USER" \
    -v db_password="$HAPROXY_OPENMANAGE_DB_PASSWORD" \
    -v db_name="$HAPROXY_OPENMANAGE_DB_NAME" <<'SQL'
SELECT format(
    'CREATE ROLE %I LOGIN PASSWORD %L',
    :'db_user',
    :'db_password'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_roles WHERE rolname = :'db_user'
)
\gexec

SELECT format(
    'ALTER ROLE %I WITH LOGIN PASSWORD %L',
    :'db_user',
    :'db_password'
)
\gexec

SELECT format(
    'CREATE DATABASE %I OWNER %I',
    :'db_name',
    :'db_user'
)
WHERE NOT EXISTS (
    SELECT 1 FROM pg_database WHERE datname = :'db_name'
)
\gexec

SELECT format(
    'ALTER DATABASE %I OWNER TO %I',
    :'db_name',
    :'db_user'
)
\gexec
SQL
if [[ $? -ne 0 ]]; then
    msg_error "Failed to provision PostgreSQL role or database"
    exit 1
fi

msg_info "Verifying PostgreSQL application connection"

PGPASSWORD="$HAPROXY_OPENMANAGE_DB_PASSWORD" \
    psql \
    -h 127.0.0.1 \
    -U "$HAPROXY_OPENMANAGE_DB_USER" \
    -d "$HAPROXY_OPENMANAGE_DB_NAME" \
    -v ON_ERROR_STOP=1 \
    -c 'SELECT current_user, current_database()' || {
    msg_error "PostgreSQL application connection failed"
    exit 1
}

msg_ok "PostgreSQL database and role configured"

msg_info "Validating Nginx configuration"

nginx -t || {
    msg_error "Nginx configuration validation failed"
    exit 1
}

msg_ok "Nginx configuration valid"

msg_info "Starting HAProxy OpenManager backend"

systemctl enable --now haproxy-openmanage.service || {
    msg_error "HAProxy OpenManager backend failed to start"
    exit 1
}

systemctl is-active --quiet haproxy-openmanage.service || {
    msg_error "HAProxy OpenManager backend is not active"
    exit 1
}

msg_info "Starting Nginx"

systemctl enable --now nginx || {
    msg_error "Failed to start Nginx"
    exit 1
}

systemctl reload nginx || {
    msg_error "Failed to reload Nginx"
    exit 1
}

msg_ok "HAProxy OpenManager and Nginx started"