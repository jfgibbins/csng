#!/usr/bin/env bash
cs_script_header "$@"

var_install="${NSAPP}-install"
if [[ ! -f "${CSNG_SCRIPTS_DIR}/install/${var_install}.sh" ]]; then
	var_install="universal-install"
fi

# db_resources

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
