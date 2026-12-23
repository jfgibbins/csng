#!/usr/bin/env bash

msg_info "Installing HAProxy"

DEBIAN_FRONTEND=noninteractive $STD apt-get \
    -o Dpkg::Options::="--force-confdef" \
    -o Dpkg::Options::="--force-confold" \
    install -y haproxy || {
        msg_error "Failed to install HAProxy"
        exit 1
    }

msg_ok "Installed HAProxy"

msg_info "Validating HAProxy configuration"

haproxy -c -f /etc/haproxy/haproxy.cfg || {
    msg_error "HAProxy configuration validation failed"
    exit 1
}

msg_ok "HAProxy configuration valid"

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

msg_ok "HAProxy is installed, configured, enabled, and running"