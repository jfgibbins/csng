
#!/usr/bin/env bash

msg_info "Configuring OpenManager agent for ${app}"

/root/cs/app/haproxy/config/patch-agent-network-interfaces.sh

AGENT_INSTALLER="/root/cs/app/haproxy/config/install-agent-linux-${var_hostname}.sh"

if [[ ! -f "${AGENT_INSTALLER}" ]]; then
    msg_error "OpenManager agent installer not found: ${AGENT_INSTALLER}"
    exit 1
fi

if [[ -z "${HAPROXY_OPENMANAGE_AGENT_TOKEN:-}" ]]; then
    msg_error "HAPROXY_OPENMANAGE_AGENT_TOKEN is not set"
    exit 1
fi

msg_info "Registering ${var_hostname} with OpenManager"

if ! printf 'Y%s\n' "${HAPROXY_OPENMANAGE_AGENT_TOKEN}" |
    bash "${AGENT_INSTALLER}"; then
    msg_error "OpenManager agent installation failed for ${var_hostname}"
    exit 1
fi

msg_ok "OpenManager agent installed for ${var_hostname}"
