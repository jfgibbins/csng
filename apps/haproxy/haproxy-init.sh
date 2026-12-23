#!/usr/bin/env bash

msg_info "Enabling and starting HAProxy"

systemctl enable haproxy || {
    msg_error "Failed to enable HAProxy"
    exit 1
}

systemctl restart haproxy || {
    msg_error "Failed to start HAProxy with deployed configuration"
    exit 1
}

systemctl is-active --quiet haproxy || {
    msg_error "HAProxy is not active"
    exit 1
}

msg_ok "HAProxy is enabled and running"
