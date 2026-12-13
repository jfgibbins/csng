#!/usr/bin/env bash
cs_script_header "$@"

ct_id 499
ct_network 10.0.4.99/8 10.0.0.1
ct_os ubuntu gold latest
ct_resources 4 8
ct_storage
ct_tag hsm

MOUNTS_ARGS+=("${mounts[@]}")

cs_script_footer

# Pass the USB bus directory rather than one enumerated device node. The
# PicoHSM can receive a new /dev/bus/usb/BBB/DDD path after reconnecting.
pct stop "$CTID"

CT_CONFIG="/etc/pve/lxc/$CTID.conf"
USB_MOUNT="lxc.mount.entry: /dev/bus/usb dev/bus/usb none bind,optional,create=dir 0 0"
USB_CGROUP="lxc.cgroup2.devices.allow: c 189:* rwm"

grep -Fqx "$USB_MOUNT" "$CT_CONFIG" || printf '%s\n' "$USB_MOUNT" >>"$CT_CONFIG"
grep -Fqx "$USB_CGROUP" "$CT_CONFIG" || printf '%s\n' "$USB_CGROUP" >>"$CT_CONFIG"

pct start "$CTID"

msg_separator
msg_custom "📦" "${GN}" "${NSAPP} container completed successfully!"
