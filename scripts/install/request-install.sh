#!/usr/bin/env bash

# This script is executed inside the newly-created LXC by cs_run_install.
# FUNCTIONS_FILE_PATH and BOOTSTRAP_PAYLOAD are supplied by the host runner.
cs_container_header

printf '%s\n' "$BOOTSTRAP_PAYLOAD" | nl -ba | batcat --language=bash
printf '%s\n' '--- Bootstrap apps ---'
# declare -p apps

cs_container_footer
