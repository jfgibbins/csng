#!/usr/bin/env bash
# Copyright (c) 2021-2026 community-scripts ORG
# Author: MickLesk (CanbiZ)
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE

COMMUNITY_SCRIPTS_URL="${COMMUNITY_SCRIPTS_URL:-https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main}"
source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/pve/vm-core.func")
load_functions

# Deployment phase timing (microsecond resolution).
TIMER_PHASE=""
TIMER_START=""

timer_mark() {
	local now="${EPOCHREALTIME/./}"
	local elapsed=0

	if [[ -n "$TIMER_PHASE" ]]; then
		elapsed=$((now - TIMER_START))
		printf '⏱ %-42s %d.%06d seconds\n' \
			"$TIMER_PHASE" \
			"$((elapsed / 1000000))" \
			"$((elapsed % 1000000))"
	fi

	TIMER_PHASE="$1"
	TIMER_START="$now"
	printf '▶ %s\n' "$TIMER_PHASE"
}

timer_finish() {
	local now="${EPOCHREALTIME/./}"
	local elapsed=$((now - TIMER_START))
	printf '⏱ %-42s %d.%06d seconds\n' \
		"$TIMER_PHASE" \
		"$((elapsed / 1000000))" \
		"$((elapsed % 1000000))"
	printf '✓ Deployment complete\n'
}

VM_UNATTENDED=1
timer_mark "Remove existing VM"

VMID=490
if [[ -f "/etc/pve/qemu-server/${VMID}.conf" ]]; then
	if [[ "$(qm status "$VMID")" == "status: running" ]]; then
		qm shutdown "$VMID" --timeout 60 --forceStop 1 || {
			msg_error "Could not stop VM ${VMID}."
			return 1
		}
	fi

	qm destroy "$VMID" --purge 1 || {
		msg_error "Could not remove VM ${VMID}."
		return 1
	}
fi

APP="picohsm"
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
SECRETS_DIR="$SCRIPT_DIR/../../secret/pki"

TEMP_DIR=$(mktemp -d)
pushd "$TEMP_DIR" > /dev/null

timer_mark "Prepare PSK secrets"
# Build stunnel's PSK secrets file with all client identities.
PICO_PSK_FILE="$TEMP_DIR/picohsm.psk"
: > "$PICO_PSK_FILE"
for identity in ucm01 ucm02 openbao; do
	key_file="$SECRETS_DIR/${identity}.psk"
	tr -d '\r\n' < "$key_file" >> "$PICO_PSK_FILE"
	printf '\n' >> "$PICO_PSK_FILE"
done
chmod 600 "$PICO_PSK_FILE"

ssh_check() {
	return 0
}

function default_settings() {
	VMID="490"
	vm_apply_machine_type q35
	DISK_SIZE="8G"
	DISK_CACHE=""
	STORAGE="secure-vm"
	HN="picohsm"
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
	CLOUDINIT_USER=root
	CLOUDINIT_NETWORK_MODE="static"
	CLOUDINIT_IP="10.0.4.90/8"
	CLOUDINIT_GW="10.0.0.1"
	CLOUDINIT_DNS="10.0.1.1"
	CLOUDINIT_SEARCH_DOMAIN=""

	vm_echo_default_settings
}

timer_mark "Preflight and VM settings"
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

timer_mark "Storage selection"
vm_select_storage "$HN"
vm_define_disk_references 2

URL="https://cloud-images.ubuntu.com/releases/server/${UBUNTU_CODENAME}/release/ubuntu-${var_version}-server-cloudimg-$(vm_arch_resolve amd64 arm64).img"
CACHE_FILE="$(vm_image_cache_path "$URL")"
timer_mark "Use updated cloud image"
[[ -s "$CACHE_FILE" ]] || {
	msg_error "Updated Ubuntu ${var_version} image is missing: ${CACHE_FILE}"
	msg_error "Run deploy update-template before deploying picohsm."
	exit 1
}
msg_ok "Using updated Ubuntu ${var_version} image: $(basename "$CACHE_FILE")"

FILE="$(basename "$CACHE_FILE")"
cp -f "$CACHE_FILE" "$FILE"

timer_mark "Prepare cloud image"
vm_prepare_cloud_image "$FILE" "$HN" || true

# The shared template is already expanded to VM_TEMPLATE_DISK_SIZE.
# Do not run vm_expand_image again here: the image already has that virtual size.

# Install the smart-card runtime, SUNET TCP proxy, and stunnel TLS-PSK transport.
timer_mark "Customize image and compile PKCS11"
virt-customize -q -a "$FILE" \
	--mkdir /etc/stunnel \
	--upload "$PICO_PSK_FILE:/etc/stunnel/pkcs11-proxy.psk" \
	--install usbutils,pcscd,pcsc-tools,opensc,libccid,p11-kit,polkitd,libpkcs11-proxy0,pkcs11-daemon,stunnel,build-essential,git,libssl-dev,autoconf,automake,libtool,pkg-config,libpcsclite-dev,qemu-guest-agent \
	--run-command 'git clone https://github.com/CardContact/sc-hsm-embedded.git /tmp/sc-hsm-embedded && git -C /tmp/sc-hsm-embedded checkout --detach d840f2de15a9c767ffe1258984c75e1abac6bf53 && cd /tmp/sc-hsm-embedded && autoreconf -fi && ./configure --prefix=/usr/local && make -j"$(nproc)" && make install && ldconfig && test -s /usr/local/lib/libsc-hsm-pkcs11.so && rm -rf /tmp/sc-hsm-embedded && apt-get purge -y build-essential git libssl-dev autoconf automake libtool pkg-config libpcsclite-dev && apt-get autoremove -y && apt-get clean' \
	--run-command 'systemctl enable pcscd.socket' \
	--run-command 'install -d -m 0755 -o root -g root /etc/stunnel && chown root:root /etc/stunnel/pkcs11-proxy.psk && chmod 0600 /etc/stunnel/pkcs11-proxy.psk && cat > /etc/stunnel/pkcs11-proxy.conf <<-"EOF"
		foreground = yes

		[pkcs11-proxy]
		accept = 0.0.0.0:2345
		connect = 127.0.0.1:2346
		PSKsecrets = /etc/stunnel/pkcs11-proxy.psk
		sslVersionMin = TLSv1.3
		EOF' \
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
		cat > /etc/systemd/system/stunnel-pkcs11-proxy-restart.service <<-EOF
		[Unit]
		Description=Restart PKCS#11 Stunnel after configuration or PSK changes

		[Service]
		Type=oneshot
		ExecStart=/usr/bin/systemctl restart stunnel@pkcs11-proxy.service
		EOF
		cat > /etc/systemd/system/stunnel-pkcs11-proxy.path <<-EOF
		[Unit]
		Description=Watch PKCS#11 Stunnel configuration and PSK

		[Path]
		PathChanged=/etc/stunnel/pkcs11-proxy.conf
		PathChanged=/etc/stunnel/pkcs11-proxy.psk
		Unit=stunnel-pkcs11-proxy-restart.service

		[Install]
		WantedBy=multi-user.target
		EOF
		systemctl daemon-reload
		systemctl enable pkcs11-daemon.service stunnel@pkcs11-proxy.service
		systemctl enable --now stunnel-pkcs11-proxy.path'

timer_mark "Create and configure VM"
vm_claim_vmid
qm create "$VMID" -agent 1${MACHINE} -tablet 0 -localtime 1 -bios ovmf${CPU_TYPE} -cores "$CORE_COUNT" -memory "$RAM_SIZE" \
	-name "$HN" -tags ca -net0 "virtio,bridge=${BRG},macaddr=${MAC}${VLAN}${MTU}" -onboot 1 -ostype l26 -scsihw virtio-scsi-pci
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
timer_mark "Proxmox cloud-init provisioning"
vm_provision "$VMID"
# Do not let Proxmox Cloud-Init run a full apt dist-upgrade on first boot.
qm set "$VMID" --ciupgrade 0 > /dev/null
qm set "$VMID" --delete cipassword > /dev/null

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

[[ -n "${HSM_USER_PIN:-}" ]] || {
	msg_error "HSM_USER_PIN is not set."
	exit 1
}

# HSM configuration and key generation run inside Cloud-Init on first boot.
HSM_KEYS=(
	"EC|secp521r1|signing|Greywolfe Root CA R1"
	"EC|secp521r1|signing|Greywolfe Root CA R2"
	"EC|secp521r1|signing|Greywolfe Intermediate CA X1"
	"EC|secp521r1|signing|Greywolfe Intermediate CA X2"
	"EC|secp521r1|signing|Greywolfe SSH CA H1"
	"EC|secp521r1|signing|Greywolfe SSH CA U1"
	"RSA|4096|encryption|OpenBao Seal"
)
timer_mark "Generate HSM initialization script"
PICO_INIT_SCRIPT="$TEMP_DIR/picohsm-init.sh"
PICO_VENDOR_FILE="$TEMP_DIR/picohsm-vendor.yaml"
{
	printf '#!/usr/bin/env bash\nset -euo pipefail\n'
	printf 'HSM_USER_PIN=%q\n' "$HSM_USER_PIN"
	cat << 'PICO_GUEST_INIT'
set -euo pipefail

pin="$HSM_USER_PIN"
module="/usr/local/lib/libsc-hsm-pkcs11.so"

pkcs11-tool --module "$module" --list-slots >/dev/null

generate_key() {
local type="$1"
local size="$2"
local purpose="$3"
local label="$4"
local key_type
local keygen
local -a usage=()

case "$type" in
	RSA)
		key_type="rsa:$size"
		keygen="--keypairgen"
		case "$purpose" in
			signing)   usage=(--usage-sign) ;;
			encryption) usage=(--usage-decrypt) ;;
			wrapping)  usage=(--usage-decrypt) ;;
			all)       usage=(--usage-sign --usage-decrypt) ;;
			*) echo "Invalid RSA purpose: $purpose" >&2; return 1 ;;
		esac
		;;
	EC)
		key_type="EC:$size"
		keygen="--keypairgen"
		case "$purpose" in
			signing|all) usage=(--usage-sign) ;;
			encryption|wrapping)
				echo "EC does not support this purpose in the UCM mapping." >&2
				return 1
				;;
			*) echo "Invalid EC purpose: $purpose" >&2; return 1 ;;
		esac
		;;
	AES)
		key_type="aes:$((size / 8))"
		keygen="--keygen"
		case "$purpose" in
			signing)
				echo "AES cannot be used for signing." >&2
				return 1
				;;
			encryption) usage=(--usage-decrypt) ;;
			wrapping) usage=(--usage-decrypt --usage-wrap) ;;
			all) usage=(--usage-decrypt --usage-wrap) ;;
			*) echo "Invalid AES purpose: $purpose" >&2; return 1 ;;
		esac
		;;
	*)
		echo "Unsupported key type: $type" >&2
		return 1
		;;
esac

case "$type" in
	RSA)
		case "$size" in
			2048|3072|4096) ;;
			*) echo "Unsupported RSA size: $size" >&2; return 1 ;;
		esac
		;;
	EC)
		case "$size" in
			prime192v1|secp224r1|prime256v1|secp384r1|secp521r1) ;;
			*) echo "Unsupported EC curve: $size" >&2; return 1 ;;
		esac
		;;
	AES)
		case "$size" in
			128|192|256) ;;
			*) echo "Unsupported AES size: $size" >&2; return 1 ;;
		esac
		;;
esac

# Reconcile the SSH CA keys: older objects may have been created with
# broader usage attributes. Keep a correctly scoped signing key; otherwise
# remove the old key pair so it can be recreated with --usage-sign.
if [[ "$type" == EC && "$purpose" == signing &&
	( "$label" == "Greywolfe SSH CA H1" || "$label" == "Greywolfe SSH CA U1" ) ]]; then
	existing_key="$(pkcs11-tool --module "$module" --login --pin "$pin" \
		--list-objects --type privkey 2>/dev/null |
		awk -v wanted="$label" '
			/^Private Key Object/ { in_key=1; match_key=0; id=""; usage=""; next }
			/^[^[:space:]]/ && !/^Private Key Object/ { in_key=0 }
			in_key && /^  label:/ {
				value=$0; sub(/^  label:[[:space:]]*/, "", value)
				match_key=(value == wanted)
			}
			in_key && match_key && /^  ID:/ {
				id=$0; sub(/^  ID:[[:space:]]*/, "", id)
			}
			in_key && match_key && /^  Usage:/ {
				usage=$0; sub(/^  Usage:[[:space:]]*/, "", usage)
				print id "|" usage
				exit
			}
		')"
	if [[ -n "$existing_key" ]]; then
		existing_id="${existing_key%%|*}"
		existing_usage="${existing_key#*|}"
		if [[ "$existing_usage" == sign ]]; then
			echo "Already exists with signing-only usage: $label"
			return 0
		fi
		[[ -n "$existing_id" ]] || {
			echo "Cannot identify existing SSH CA key pair: $label" >&2
			return 1
		}
		echo "Replacing incorrectly scoped SSH CA key: $label (usage: $existing_usage)"
		pkcs11-tool --module "$module" --login --pin "$pin" \
			--delete-object --type privkey --id "$existing_id"
		pkcs11-tool --module "$module" --login --pin "$pin" \
			--delete-object --type pubkey --id "$existing_id"
	fi
fi

if (set +o pipefail; pkcs11-tool --module "$module" \
	--login --pin "$pin" \
	--list-objects --type privkey 2>/dev/null |
	sed -n 's/^  label:[[:space:]]*//p' | grep -Fxq "$label"); then
	echo "Already exists: $label"
	return 0
fi

if [[ "$type" == AES ]] &&
	(set +o pipefail; pkcs11-tool --module "$module" \
		--login --pin "$pin" \
		--list-objects --type secrkey 2>/dev/null |
		sed -n 's/^  label:[[:space:]]*//p' | grep -Fxq "$label"); then
	echo "Already exists: $label"
	return 0
fi

echo "Generating $type $size ($purpose): $label"

pkcs11-tool --module "$module" \
	--login --pin "$pin" \
	"$keygen" \
	--key-type "$key_type" \
	--label "$label" \
	"${usage[@]}"
}

for definition in "$@"; do
IFS='|' read -r type size purpose label <<< "$definition"
generate_key "$type" "$size" "$purpose" "$label"
done
PICO_GUEST_INIT
} > "$PICO_INIT_SCRIPT"
chmod 0700 "$PICO_INIT_SCRIPT"

PICO_INIT_B64="$(base64 -w0 "$PICO_INIT_SCRIPT")"
cat > "$PICO_VENDOR_FILE" << EOF
#cloud-config
write_files:
  - path: /usr/local/sbin/picohsm-init
    owner: root:root
    permissions: '0700'
    encoding: b64
    content: $PICO_INIT_B64
runcmd:
  - [ /bin/bash, /usr/local/sbin/picohsm-init,
      "EC|secp521r1|signing|Greywolfe Root CA R1",
      "EC|secp521r1|signing|Greywolfe Root CA R2",
      "EC|secp521r1|signing|Greywolfe Intermediate CA X1",
      "EC|secp521r1|signing|Greywolfe Intermediate CA X2",
      "EC|secp521r1|signing|Greywolfe SSH CA H1",
      "EC|secp521r1|signing|Greywolfe SSH CA U1",
      "RSA|4096|encryption|OpenBao Seal" ]
EOF

timer_mark "Prepare cloud-init vendor data"
PICO_VENDOR_NAME="picohsm-vendor-$VMID.yaml"
PICO_VENDOR_VOLID="$CLOUDINIT_SNIPPET_STORAGE:snippets/$PICO_VENDOR_NAME"
PICO_VENDOR_PATH="$(pvesm path "$PICO_VENDOR_VOLID")"
install -D -m 0600 "$PICO_VENDOR_FILE" "$PICO_VENDOR_PATH"

existing_cicustom="$(qm config "$VMID" | awk -F': ' '$1 == "cicustom" {print $2}')"
if [[ -n "$existing_cicustom" ]]; then
	new_cicustom="${existing_cicustom},vendor=$PICO_VENDOR_VOLID"
else
	new_cicustom="vendor=$PICO_VENDOR_VOLID"
fi
qm set "$VMID" --cicustom "$new_cicustom" > /dev/null
qm cloudinit update "$VMID"

timer_mark "Start VM and wait for IP"
vm_start_vm
vm_wait_for_ip

# Cloud-Init performs the HSM initialization and key generation before completing.
timer_mark "Wait for cloud-init and HSM initialization"
cloud_init_result=""
cloud_init_done=0
for attempt in {1..120}; do
	if cloud_init_result="$(qm guest exec "$VMID" --timeout 30 -- /bin/bash -c 'cloud-init status --long' 2> /dev/null)" &&
		jq -e '."out-data" | test("status: done") and test("errors: \\[\\]")' > /dev/null <<< "$cloud_init_result"; then
		cloud_init_done=1
		break
	fi
	if ((attempt < 120)); then sleep 5; fi
done
if ((!cloud_init_done)); then
	msg_error "Cloud-Init HSM initialization/key generation did not complete within 10 minutes in VM $VMID."
	jq -r '."err-data" // ."out-data" // empty' <<< "$cloud_init_result" >&2
	exit 1
fi

# Remove the one-time vendor-data configuration after successful initialization.
timer_mark "Remove temporary cloud-init configuration"
qm set "$VMID" --delete cicustom > /dev/null
qm cloudinit update "$VMID"
rm -f "$PICO_VENDOR_PATH"

timer_mark "Final summary"
vm_print_summary
timer_finish
vm_finish
