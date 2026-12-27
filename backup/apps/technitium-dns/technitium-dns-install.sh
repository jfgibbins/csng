#!/usr/bin/env bash

msg_info "Installing ASP.NET Core Runtime"
DEBIAN_FRONTEND=noninteractive $STD apt \
    -o Dpkg::Options::="--force-confold" \
    install -y aspnetcore-runtime-10.0
msg_ok "Installed ASP.NET Core Runtime"

fetch_and_deploy_from_url \
    "https://download.technitium.com/dns/DnsServerPortable.tar.gz" \
    "/opt/technitium/dns"

msg_info "Preparing Technitium DNS"
install -d -o dns-server -g dns-server -m 750 \
    /var/log/technitium/dns
msg_ok "Prepared Technitium DNS"

msg_info "Starting Technitium DNS"
systemctl enable -q --now dns.service
systemctl is-active --quiet dns.service ||
    { msg_error "Technitium DNS failed to start"; exit 1; }
msg_ok "Technitium DNS is running"