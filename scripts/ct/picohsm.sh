#!/usr/bin/env bash
cs_script_header "$@"

ct_id 499
ct_network 10.0.4.99/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 4 8
ct_storage
ct_tag hsm

mounts+=(--dev0 "path=/dev/bus/usb/003/012")

MOUNTS_ARGS+=("${mounts[@]}")

cs_script_footer

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
