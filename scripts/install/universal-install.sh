#!/usr/bin/env bash
cs_container_header

msg_info "Installing Universal"
msg_ok "Installed Universal"

cs_run_apps() {
	local CSNG_APP_STAGE CSNG_APP_NAME CSNG_APP_PATH CSNG_APP_RC
	local CSNG_APP_MANIFEST CSNG_APP_SCRIPT
	local -a CSNG_APP_PATHS=()

	((${#apps[@]})) || return 0

	CSNG_APP_MANIFEST="$(mktemp)" || return 1
	CSNG_APP_SCRIPT="$(mktemp)" || {
		rm -f "$CSNG_APP_MANIFEST"
		return 1
	}

	if ! curl -fsS http://csng.gw/apps/.manifest -o "$CSNG_APP_MANIFEST"; then
		msg_error "Could not retrieve the application manifest."
		rm -f "$CSNG_APP_MANIFEST" "$CSNG_APP_SCRIPT"
		return 1
	fi

	for CSNG_APP_STAGE in install configure initialize; do
		for app in "${apps[@]}"; do
			CSNG_APP_NAME="${app}-${CSNG_APP_STAGE}.sh"

			mapfile -t CSNG_APP_PATHS < <(
				awk -v name="$CSNG_APP_NAME" '$1 == name {print $2}' "$CSNG_APP_MANIFEST"
			)

			for CSNG_APP_PATH in "${CSNG_APP_PATHS[@]}"; do
				msg_info "${app}: ${CSNG_APP_STAGE} (${CSNG_APP_PATH})"

				if ! curl -fsS \
					"http://csng.gw/apps/${CSNG_APP_PATH}" \
					-o "$CSNG_APP_SCRIPT"; then
					msg_error "Could not retrieve ${CSNG_APP_PATH}."
					rm -f "$CSNG_APP_MANIFEST" "$CSNG_APP_SCRIPT"
					return 1
				fi

				if source "$CSNG_APP_SCRIPT"; then
					:
				else
					CSNG_APP_RC=$?
					msg_error "${CSNG_APP_NAME} failed (exit code: ${CSNG_APP_RC})."
					rm -f "$CSNG_APP_MANIFEST" "$CSNG_APP_SCRIPT"
					return "$CSNG_APP_RC"
				fi
			done
		done
	done

	rm -f "$CSNG_APP_MANIFEST" "$CSNG_APP_SCRIPT"
}

cs_run_apps || exit $?

cs_container_footer

msg_custom "📦" "${GN}" "${app} container initialized successfully!"
msg_custom "⚙️" "${BL}" "Application URL"
# msg_url "🌐" "Stats" "http://${LOCAL_IP}:3142/acng-report.html"
