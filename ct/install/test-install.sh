#!/usr/bin/env bash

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
    local name="${1:-${NSAPP:-${APP:-test}}}"
    local container defaults builds config networks network dns tags mounts accounts os
    local os_name os_version os_build codename cores memory_gib disk network_id network_name
    local service pool type mountpoint account uid description
    local -a rows=()

    : "${CSNG_API_URL:=http://10.0.0.91:3000}"

    container="$(csng_api_get containers "name=eq.${name}")" || return $?
    [[ "$(jq -r 'length' <<<"$container")" == 1 ]] || {
        msg_error "PostgREST: expected one containers row for '${name}'"
        return 1
    }

    defaults="$(csng_api_get deployment_defaults 'id=eq.true')" || return $?
    [[ "$(jq -r 'length' <<<"$defaults")" == 1 ]] || {
        msg_error "PostgREST: expected one deployment_defaults row"
        return 1
    }

    builds="$(csng_api_get container_builds "container_name=eq.${name}")" || return $?
    config="$(csng_api_get container_config "container_name=eq.${name}")" || return $?
    networks="$(csng_api_get container_networks "container_name=eq.${name}" 'order=interface_name')" || return $?
    dns="$(csng_api_get container_dns "container_name=eq.${name}" 'order=priority')" || return $?
    mounts="$(csng_api_get container_mounts "container_name=eq.${name}" 'order=mount_id')" || return $?
    tags="$(csng_api_get container_tags "container_name=eq.${name}" 'order=tag')" || return $?
    accounts="$(csng_api_get container_service_accounts "container_name=eq.${name}" 'order=account')" || return $?

    os_name="$(jq -r '.[0].os_name' <<<"$defaults")"
    os_version="$(jq -r '.[0].os_version' <<<"$defaults")"
    os_build="$(jq -r '.[0].os_build' <<<"$defaults")"
    os_build="$(jq -r '.[0].build // empty' <<<"$builds")"
    os_build="${os_build:-$(jq -r '.[0].os_build' <<<"$defaults")}"

    os="$(csng_api_get operating_systems "name=eq.${os_name}" "version=eq.${os_version}")" || return $?
    [[ "$(jq -r 'length' <<<"$os")" == 1 ]] || {
        msg_error "PostgREST: operating_systems has no ${os_name}/${os_version} row"
        return 1
    }
    codename="$(jq -r '.[0].codename' <<<"$os")"

    ct_os "$os_name" "$os_build" "$os_version"
    var_os="${os_name}_${codename}"
    var_version="$os_build"

    cores="$(jq -r '.[0].cores // $d[0].cores' --argjson d "$defaults" <<<"$config")"
    memory_gib="$(jq -r '.[0].memory_gib // $d[0].memory_gib' --argjson d "$defaults" <<<"$config")"
    disk="$(jq -r '.[0].disk // $d[0].disk' --argjson d "$defaults" <<<"$config")"
    ct_resources "$cores" "$memory_gib" "$disk"

    network_id="$(jq -r '.[0].network_id // empty' <<<"$networks")"
    network_name="$(jq -r '.[0].network_name // $d[0].network_name' --argjson d "$defaults" <<<"$networks")"
    if [[ -n "$network_id" ]]; then
        network="$(csng_api_get networks "id=eq.${network_id}")" || return $?
    else
        network="$(csng_api_get networks "name=eq.${network_name}")" || return $?
    fi
    [[ "$(jq -r 'length' <<<"$network")" == 1 ]] || {
        msg_error "PostgREST: network '${network_name}' could not be resolved"
        return 1
    }

    var_brg="$(jq -r '.[0].bridge' <<<"$network")"
    var_gateway="$(jq -r '.[0].gateway // empty' <<<"$networks")"
    var_gateway="${var_gateway:-$(jq -r '.[0].gateway // empty' <<<"$network")}"
    var_net="$(jq -r '.[0].ip_config // empty' <<<"$networks")"
    var_net="${var_net:-$(jq -r '.[0].ip_config' <<<"$defaults")}"

    var_ns="$(jq -r '[.[].address] | join(" ")' <<<"$dns")"
    var_ns="${var_ns:-$(jq -r '.[0].dns' <<<"$defaults")}"

    var_container_storage="$(jq -r '.[0].container_storage' <<<"$defaults")"
    var_template_storage="$(jq -r '.[0].template_storage' <<<"$defaults")"
    var_tags="$(jq -r '[.[].tag] | join(";")' <<<"$tags")"

    mapfile -t rows < <(jq -c '.[]' <<<"$mounts")
    for row in "${rows[@]}"; do
        service="$(jq -r '.service // empty' <<<"$row")"
        pool="$(jq -r '.pool // empty' <<<"$row")"
        type="$(jq -r '.type // empty' <<<"$row")"
        mountpoint="$(jq -r '.mountpoint // empty' <<<"$row")"
        [[ -n "$service" && -n "$pool" && -n "$type" && -n "$mountpoint" ]] || {
            msg_error "Database mount row for '${name}' is missing service/pool/type/mountpoint"
            return 1
        }
        create_bind_mount "$service" "$pool" "$type" "$mountpoint" || return $?
    done

    mapfile -t rows < <(jq -c '.[]' <<<"$accounts")
    for row in "${rows[@]}"; do
        account="$(jq -r '.account' <<<"$row")"
        uid="$(jq -r '.uid' <<<"$row")"
        description="$(jq -r '.description // empty' <<<"$row")"
        create_service_account "$account" "$uid" "$description" || return $?
    done

    msg_ok "Loaded deployment '${name}' from PostgREST (${CSNG_API_URL})"
}

cs_container_header
csng_api_deployment "${NSAPP:-${APP:-test}}" || return $?
cs_container_footer
