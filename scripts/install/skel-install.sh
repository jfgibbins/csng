#!/usr/bin/env bash
cs_container_header

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
msg_url "🌐" "Stats" "http://${LOCAL_IP}:6789"
