#!/usr/bin/env bash

APP=test
cs_script_header test

: "${CSNG_API_URL:=http://10.0.0.91:3000}"
export CSNG_API_URL

csng_api_get() {
	local resource="$1"
	shift
	local parameter
	local -a args=(--get --data-urlencode 'select=*' --connect-timeout 3 --max-time 15)
	for parameter in "$@"; do
		args+=(--data-urlencode "$parameter")
	done
	curl --fail-with-body --silent --show-error \
		"${args[@]}" "${CSNG_API_URL}/${resource}"
}

csng_api_deployment() {
	local name="${1:-test}"
	local container defaults builds config networks dns tags mounts accounts os network
	local os_name os_version os_build codename cores memory_gib disk network_id network_name
	local service pool type mountpoint account uid description row
	local -a rows=()

	container="$(csng_api_get containers "name=eq.${name}")" || return $?
	[[ "$(jq -r 'length' <<< "$container")" == 1 ]] || {
		msg_error "PostgREST: expected exactly one containers row for '${name}'"
		return 1
	}

	defaults="$(csng_api_get deployment_defaults 'id=eq.true')" || return $?
	[[ "$(jq -r 'length' <<< "$defaults")" == 1 ]] || {
		msg_error "PostgREST: expected exactly one deployment_defaults row"
		return 1
	}

	builds="$(csng_api_get container_builds "container_name=eq.${name}")" || return $?
	config="$(csng_api_get container_config "container_name=eq.${name}")" || return $?
	networks="$(csng_api_get container_networks "container_name=eq.${name}" 'order=interface_name')" || return $?
	dns="$(csng_api_get container_dns "container_name=eq.${name}" 'order=priority')" || return $?
	tags="$(csng_api_get container_tags "container_name=eq.${name}" 'order=tag')" || return $?
	mounts="$(csng_api_get container_mounts "container_name=eq.${name}" 'order=mount_id')" || return $?
	accounts="$(csng_api_get container_service_accounts "container_name=eq.${name}" 'order=account')" || return $?

	local -a settings

	mapfile -t settings < <(
		jq -r --argjson b "$builds" --argjson c "$config" '[
		.[0].os_name,
		(if ($b[0].build // "") == "" then .[0].os_build else $b[0].build end),
		.[0].os_version,
		($c[0].cores // .[0].cores),
		($c[0].memory_gib // .[0].memory_gib),
		($c[0].disk // .[0].disk)
	][]' <<< "$defaults"
	)

	ct_os "${settings[@]:0:3}"
	ct_resources "${settings[@]:3:3}"

	network_id="$(jq -r '.[0].network_id // empty' <<< "$networks")"
	network_name="$(jq -r '.[0].network_name // $d[0].network_name' --argjson d "$defaults" <<< "$networks")"
	if [[ -n "$network_id" ]]; then
		network="$(csng_api_get networks "id=eq.${network_id}")" || return $?
	else
		network="$(csng_api_get networks "name=eq.${network_name}")" || return $?
	fi
	[[ "$(jq -r 'length' <<< "$network")" == 1 ]] || {
		msg_error "PostgREST: network '${network_name}' could not be resolved"
		return 1
	}

	var_brg="$(jq -r '.[0].bridge' <<< "$network")"
	var_gateway="$(jq -r '.[0].gateway // empty' <<< "$networks")"
	var_gateway="${var_gateway:-$(jq -r '.[0].gateway // empty' <<< "$network") }"
	var_gateway="${var_gateway% }"
	var_net="$(jq -r '.[0].ip_config // empty' <<< "$networks")"
	var_net="${var_net:-$(jq -r '.[0].ip_config' <<< "$defaults") }"
	var_net="${var_net% }"
	var_ns="$(jq -r '[.[].address] | join(" ")' <<< "$dns")"
	var_ns="${var_ns:-$(jq -r '.[0].dns' <<< "$defaults") }"
	var_ns="${var_ns% }"

	var_container_storage="$(jq -r '.[0].container_storage' <<< "$defaults")"
	var_template_storage="$(jq -r '.[0].template_storage' <<< "$defaults")"
	CONTAINER_STORAGE="$var_container_storage"
	TEMPLATE_STORAGE="$var_template_storage"
	export CONTAINER_STORAGE TEMPLATE_STORAGE
	var_tags="$(jq -r '[.[].tag] | join(";")' <<< "$tags")"

	mapfile -t rows < <(jq -c '.[]' <<< "$mounts")
	for row in "${rows[@]}"; do
		service="$(jq -r '.service // empty' <<< "$row")"
		pool="$(jq -r '.pool // empty' <<< "$row")"
		type="$(jq -r '.type // empty' <<< "$row")"
		mountpoint="$(jq -r '.mountpoint // empty' <<< "$row")"
		[[ -n "$service" && -n "$pool" && -n "$type" && -n "$mountpoint" ]] || {
			msg_error "Mount row for '${name}' is missing service/pool/type/mountpoint"
			return 1
		}
		create_bind_mount "$service" "$pool" "$type" "$mountpoint" || return $?
	done

	mapfile -t rows < <(jq -c '.[]' <<< "$accounts")
	for row in "${rows[@]}"; do
		account="$(jq -r '.account' <<< "$row")"
		uid="$(jq -r '.uid' <<< "$row")"
		description="$(jq -r '.description // empty' <<< "$row")"
		create_service_account "$account" "$uid" "$description" || return $?
	done

	msg_ok "Loaded '${name}' deployment from PostgREST: ${CSNG_API_URL}"
}

# Resolve the installer locally when cs_run_install requests install/test-install.sh.
export COMMUNITY_SCRIPTS_ROOT="${COMMUNITY_SCRIPTS_ROOT:-/perf/appdata/vscode/vscode/csng/scripts}"
var_install="test-install"
csng_api_deployment "${NSAPP:-test}" || return $?
cs_script_footer
