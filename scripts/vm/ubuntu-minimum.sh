#!/usr/bin/env bash
# Copyright (c) 2021-2026 community-scripts ORG
# Author: MickLesk (CanbiZ)
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE

COMMUNITY_SCRIPTS_URL="${COMMUNITY_SCRIPTS_URL:-https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main}"
source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/pve/vm-core.func")
load_functions
VM_UNATTENDED=1

APP="Ubuntu"
APP_TYPE="vm"
NSAPP="ubuntu-vm"
var_os="ubuntu"
var_version="26.10"
UBUNTU_CODENAME="stonking"

GEN_MAC=02:$(openssl rand -hex 5 | sed 's/\(..\)/\1:/g; s/.$//')
RANDOM_UUID="$(cat /proc/sys/kernel/random/uuid)"
METHOD="default"
THIN="discard=on,ssd=1,"
USE_CLOUD_INIT="yes"

set -e
trap 'error_handler $LINENO "$BASH_COMMAND"' ERR
trap cleanup EXIT

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
SECRETS_DIR="$SCRIPT_DIR/../../bootstrap"

TEMP_DIR=$(mktemp -d)
pushd "$TEMP_DIR" > /dev/null

# Build stunnel's PSK secrets file with all client identities.
PICO_PSK_FILE="$TEMP_DIR/pico-hsm.psk"
: > "$PICO_PSK_FILE"
for identity in ucm-root openbao ucm-intermediate; do
	key_file="$SECRETS_DIR/${identity}.psk"
	# printf '%s:' "$identity" >> "$PICO_PSK_FILE"
	tr -d '\r\n' < "$key_file" >> "$PICO_PSK_FILE"
	printf '\n' >> "$PICO_PSK_FILE"
done
chmod 600 "$PICO_PSK_FILE"

ssh_check() {
	return 0
}

function default_settings() {
	VMID="100"
	vm_apply_machine_type q35
	DISK_SIZE="8G"
	DISK_CACHE=""
	HN="ubuntu"
	CPU_TYPE=" -cpu host"
	CORE_COUNT="1"
	RAM_SIZE="1024"
	BRG="vmbr0"
	MAC="$GEN_MAC"
	VLAN=""
	MTU=""
	START_VM="yes"
	METHOD="default"

	# Cloud-Init configuration
	USE_CLOUD_INIT="yes"
	CLOUDINIT_USER="ubuntu"
	CLOUDINIT_PASSWORD="changeme"
	CLOUDINIT_NETWORK_MODE="static"
	CLOUDINIT_IP="10.1.1.100/8"
	CLOUDINIT_GW="10.0.0.1"
	CLOUDINIT_DNS="10.0.1.1"
	CLOUDINIT_SEARCH_DOMAIN=""

	vm_echo_default_settings
}

vm_preflight
vm_require_tools virt-customize
default_settings

# Select the first active image-capable storage when none is specified.
if [[ -z "${STORAGE:-}" ]]; then
	STORAGE="$(pvesm status -content images 2> /dev/null | awk 'NR > 1 && $3 == "active" {print $1; exit}')"
fi
[[ -n "$STORAGE" ]] || {
	msg_error "No active image-capable storage pool is available."
	exit 119
}

# Static Cloud-Init networking requires storage supporting snippets.
if [[ -z "${CLOUDINIT_SNIPPET_STORAGE:-}" ]]; then
	CLOUDINIT_SNIPPET_STORAGE="$(pvesm status -content snippets 2> /dev/null | awk 'NR > 1 && $3 == "active" {print $1; exit}')"
fi
[[ -n "$CLOUDINIT_SNIPPET_STORAGE" ]] || {
	msg_error "Static Cloud-Init networking requires active storage with Snippets content."
	msg_warn "Enable Snippets on a directory storage or set CLOUDINIT_SNIPPET_STORAGE."
	exit 119
}

vm_select_storage "$HN"
vm_define_disk_references 2

URL="https://cloud-images.ubuntu.com/releases/server/${UBUNTU_CODENAME}/release/ubuntu-${var_version}-server-cloudimg-$(vm_arch_resolve amd64 arm64).img"
CACHE_FILE="$(vm_image_cache_path "$URL")"
vm_fetch_image "$URL" "$CACHE_FILE" --cache --min-bytes 100000000

FILE="$(basename "$CACHE_FILE")"
cp -f "$CACHE_FILE" "$FILE"

vm_prepare_cloud_image "$FILE" "$HN" || true

# Expand the guest filesystem before installing packages and compiling PKCS#11.
vm_expand_image "$FILE" "$DISK_SIZE"

# Install the smart-card runtime, SUNET TCP proxy, and stunnel TLS-PSK transport.
virt-customize -q -a "$FILE" \
	--mkdir /etc/pkcs11-proxy \
	--upload "$PICO_PSK_FILE:/etc/pkcs11-proxy/pico-hsm.psk" \
	--install usbutils,pcscd,pcsc-tools,opensc,libccid,p11-kit,polkitd,libpkcs11-proxy0,pkcs11-daemon,stunnel,build-essential,git,libssl-dev,autoconf,automake,libtool,pkg-config,libpcsclite-dev \
	--run-command 'git clone https://github.com/CardContact/sc-hsm-embedded.git /tmp/sc-hsm-embedded && git -C /tmp/sc-hsm-embedded checkout --detach d840f2de15a9c767ffe1258984c75e1abac6bf53 && cd /tmp/sc-hsm-embedded && autoreconf -fi && ./configure --prefix=/usr/local && make -j"$(nproc)" && make install && ldconfig && test -s /usr/local/lib/libsc-hsm-pkcs11.so && rm -rf /tmp/sc-hsm-embedded && apt-get purge -y build-essential git libssl-dev autoconf automake libtool pkg-config libpcsclite-dev && apt-get autoremove -y && apt-get clean' \
	--run-command 'printf "%s\n" \
		"polkit.addRule(function(action, subject) {" \
		"    if (subject.user == \"ubuntu\" &&" \
		"        (action.id == \"org.debian.pcsc-lite.access_pcsc\" ||" \
		"         action.id == \"org.debian.pcsc-lite.access_card\")) {" \
		"        return polkit.Result.YES;" \
		"    }" \
		"});" \
		> /etc/polkit-1/rules.d/50-picohsm.rules' \
	--run-command 'systemctl enable pcscd.socket' \
	--run-command 'groupadd --system stunnel4 && useradd --system --gid stunnel4 --home-dir /var/lib/stunnel4 --no-create-home --shell /usr/sbin/nologin stunnel4 && install -d -m 0750 -o root -g stunnel4 /etc/stunnel && chown root:stunnel4 /etc/pkcs11-proxy/pico-hsm.psk && chmod 0640 /etc/pkcs11-proxy/pico-hsm.psk && cat > /etc/stunnel/pkcs11-proxy.conf <<-"EOF"
		foreground = yes
		setuid = stunnel4
		setgid = stunnel4

		[pkcs11-proxy]
		accept = 0.0.0.0:2345
		connect = 127.0.0.1:2346
		PSKsecrets = /etc/pkcs11-proxy/pico-hsm.psk
		sslVersionMin = TLSv1.3
		EOF
		chown root:stunnel4 /etc/stunnel/pkcs11-proxy.conf && chmod 0640 /etc/stunnel/pkcs11-proxy.conf' \
	--run-command 'cat > /etc/systemd/system/pkcs11-daemon.service <<-"EOF"
		[Unit]
		Description=PKCS#11 proxy for Pico-HSM
		Wants=network-online.target pcscd.socket
		After=network-online.target pcscd.socket

		[Service]
		Type=simple
		Environment=PKCS11_DAEMON_SOCKET=tcp://127.0.0.1:2346
		ExecStart=/usr/bin/pkcs11-daemon /usr/local/lib/libsc-hsm-pkcs11.so
		Restart=on-failure
		RestartSec=5

		[Install]
		WantedBy=multi-user.target
		EOF
		systemctl enable pkcs11-daemon.service stunnel@pkcs11-proxy.service'

vm_claim_vmid
qm create "$VMID" -agent 1${MACHINE} -tablet 0 -localtime 1 -bios ovmf${CPU_TYPE} -cores "$CORE_COUNT" -memory "$RAM_SIZE" \
	-name "$HN" -tags community-script -net0 "virtio,bridge=${BRG},macaddr=${MAC}${VLAN}${MTU}" -onboot 1 -ostype l26 -scsihw virtio-scsi-pci
vm_mark_created

vm_alloc_efi_disk "$DISK0"
vm_import_disk "$VMID" "$FILE" "$STORAGE" "$DISK_IMPORT_FORMAT"
qm set "$VMID" \
	-efidisk0 "${DISK0_REF}${FORMAT}" \
	-scsi0 "${VM_IMPORTED_DISK},${DISK_CACHE}${THIN}size=${DISK_SIZE}" \
	-boot order=scsi0 \
	-serial0 socket \
	-usb0 host=2e8a:10fd > /dev/null

set_description
vm_resize_disk

# Core reads CLOUDINIT_* variables, not the old CI_* names.
vm_provision "$VMID"

# Match the guest interface by MAC to avoid interface-renaming problems.
setup_cloud_init_network_no_rename \
	"$VMID" \
	"$MAC" \
	"$CLOUDINIT_IP" \
	"$CLOUDINIT_GW" \
	"$CLOUDINIT_DNS" \
	"$CLOUDINIT_SEARCH_DOMAIN"

if [ "$USE_CLOUD_INIT" = "yes" ] && declare -f display_cloud_init_info > /dev/null 2>&1; then
	display_cloud_init_info "$VMID" "$HN"
fi

vm_start_vm
vm_wait_for_ip
vm_print_summary
vm_finish
