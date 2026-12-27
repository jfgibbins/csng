msg_info "Checking HAProxy OpenManager frontend and API"

for attempt in {1..30}; do
    if curl -fsS "http://127.0.0.1:${HAPROXY_OPENMANAGE_PORT}/" >/dev/null &&
       curl -fsS "http://127.0.0.1:${HAPROXY_OPENMANAGE_PORT}/health" >/dev/null &&
       curl -fsS "http://127.0.0.1:${HAPROXY_OPENMANAGE_PORT}/api/health" >/dev/null; then
        break
    fi

    if ((attempt == 30)); then
        msg_error "HAProxy OpenManager frontend or API health check failed"
        exit 1
    fi

    sleep 2
done

msg_ok "HAProxy OpenManager frontend and API are responding"