#!/usr/bin/env bash
printf 'container args:\n'
printf '  %s\n' "$@"
read -r -p 'Press Enter to continue...'
printf '  %s\n' "$var_hostname"
read -r -p 'Press Enter to continue...'

cs_script_header
printf '  %s\n' "$var_hostname"
read -r -p 'Press Enter to continue...'

cs_script_body

cs_script_footer
