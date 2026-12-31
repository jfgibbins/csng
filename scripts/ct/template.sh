#!/usr/bin/env bash
tpl_os
cs_script_header "$@"

if [[ -z "${var_install:-}" ]]; then
	case ${var_build} in
		"") var_install="image-update" ;;
		gold) var_install="gold-${var_os%%_*}" ;;
		dotnet | nodejs | go | uv) var_install="install-${var_build}" ;;
		*) var_install="${var_os}-${var_build}" ;;
	esac
fi

ct_resources 4 8 8

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} image completed successfully!"
