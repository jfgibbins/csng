#!/usr/bin/env bash
cs_script_header "$@"

ct_id 499
ct_network 10.0.4.99/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 4 8
ct_storage
ct_tag hsm

mounts=(--dev0 "path=/dev/picohsm,uid=0,gid=0,mode=0660")
MOUNTS_ARGS+=("${mounts[@]}")

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
