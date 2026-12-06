#!/usr/bin/env bash
source /dev/stdin <<< "$FUNCTIONS_FILE_PATH"
cs_container_header

setup_dotnet

cs_container_footer
msg_ok "Clone complete."
