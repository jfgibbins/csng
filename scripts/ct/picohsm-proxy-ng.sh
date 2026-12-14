#!/usr/bin/env bash
# Copyright (c) 2021-2026 community-scripts ORG
# Author: MickLesk (CanbiZ)
# License: MIT | https://github.com/community-scripts/ProxmoxVE/raw/main/LICENSE
qm stop 499
qm destroy 499
#var CSNG_PASSWORD
source ../../bootstrap/csng.secret

COMMUNITY_SCRIPTS_URL="${COMMUNITY_SCRIPTS_URL:-https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main}"
source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/pve/vm-core.func")
load_functions
APP="Picohsm Proxy-NG"
APP_TYPE="vm"
NSAPP="picohsm-vm"
GEN_MAC=02:$(openssl rand -hex 5 | awk '{print toupper($0)}' | sed 's/\(..\)/\1:/g; s/.$//')
RANDOM_UUID="$(cat /proc/sys/kernel/random/uuid)"
METHOD=""
var_os="ubuntu"
var_version="stonking"
THIN="discard=on,ssd=1,"
USE_CLOUD_INIT="no"
set -Eeo pipefail
shopt -s inherit_errexit
trap 'error_handler $LINENO "$BASH_COMMAND"' ERR
trap cleanup EXIT
trap 'post_update_to_api "failed" "130"' SIGINT
trap 'post_update_to_api "failed" "143"' SIGTERM
trap 'post_update_to_api "failed" "129"; exit 129' SIGHUP

TEMP_DIR=$(mktemp -d)
pushd "$TEMP_DIR" > /dev/null

vm_preflight
vm_require_tools virt-customize
function select_os() {
	if [[ -n "${1:-}" ]]; then
		var_version="$1"
	elif [[ "${VM_UNATTENDED:-0}" == "1" ]]; then
		var_version="${VM_OS_VERSION:-$var_version}"
	elif vm_dialog radiolist "UBUNTU VERSION" "Choose the Ubuntu release to install" --cancel-button Exit-Script 13 60 4 \
		"26.10" "Ubuntu 26.10 (Stonking)" OFF \
		"26.04" "Ubuntu 26.04 LTS (Resolute)" ON \
		"24.04" "Ubuntu 24.04 LTS (Noble)" OFF \
		"22.04" "Ubuntu 22.04 LTS (Jammy)" OFF; then
		var_version="$VM_DIALOG_RESULT"
	else
		exit_script
	fi
	case "$var_version" in
		26.10) UBUNTU_CODENAME="stonking" ;;
		26.04) UBUNTU_CODENAME="resolute" ;;
		24.04) UBUNTU_CODENAME="noble" ;;
		22.04) UBUNTU_CODENAME="jammy" ;;
		*)
			msg_error "Unsupported Ubuntu version '${var_version}'"
			exit 1
			;;
	esac
	APP="Ubuntu ${var_version}"
}

header_info
echo -e "\n Loading..."
function default_settings() {
	select_os "${VM_OS_VERSION:-}"
	VMID=499
	vm_apply_machine_type "q35"
	DISK_SIZE="8G"
	DISK_CACHE=""
	HN="picohsm"
	CPU_TYPE=""
	CORE_COUNT="1"
	RAM_SIZE="512"
	BRG="vmbr0"
	MAC="$GEN_MAC"
	VLAN=""
	MTU=""
	START_VM="yes"
	METHOD="default"
	echo -e "${CONTAINERID}${BOLD}${DGN}Virtual Machine ID: ${BGN}${VMID}${CL}"
	echo -e "${CONTAINERTYPE}${BOLD}${DGN}Machine Type: ${BGN}$(vm_machine_type_label "$MACHINE_TYPE")${CL}"
	echo -e "${DISKSIZE}${BOLD}${DGN}Disk Size: ${BGN}${DISK_SIZE}${CL}"
	echo -e "${DISKSIZE}${BOLD}${DGN}Disk Cache: ${BGN}None${CL}"
	echo -e "${HOSTNAME}${BOLD}${DGN}Hostname: ${BGN}${HN}${CL}"
	echo -e "${OS}${BOLD}${DGN}CPU Model: ${BGN}$(vm_cpu_model_label)${CL}"
	echo -e "${CPUCORE}${BOLD}${DGN}CPU Cores: ${BGN}${CORE_COUNT}${CL}"
	echo -e "${RAMSIZE}${BOLD}${DGN}RAM Size: ${BGN}${RAM_SIZE}${CL}"
	echo -e "${CLOUD}${BOLD}${DGN}Cloud-Init: ${BGN}${USE_CLOUD_INIT}${CL}"
	echo -e "${BRIDGE}${BOLD}${DGN}Bridge: ${BGN}${BRG}${CL}"
	echo -e "${MACADDRESS}${BOLD}${DGN}MAC Address: ${BGN}${MAC}${CL}"
	echo -e "${VLANTAG}${BOLD}${DGN}VLAN: ${BGN}Default${CL}"
	echo -e "${DEFAULT}${BOLD}${DGN}Interface MTU Size: ${BGN}Default${CL}"
	echo -e "${GATEWAY}${BOLD}${DGN}Start VM when completed: ${BGN}${START_VM}${CL}"
	echo -e "${CREATING}${BOLD}${DGN}Creating a ${APP} using the above default settings${CL}"
}
function advanced_settings() {
	METHOD="advanced"
	select_os
	echo -e "${CLOUD}${BOLD}${DGN}Cloud-Init: ${BGN}${USE_CLOUD_INIT}${CL}"
	vm_prompt_vmid "${VMID:-499}"
	vm_prompt_machine_type "q35"
	vm_prompt_disk_size "${DISK_SIZE:-8G}" "Set Disk Size in GiB (e.g., 10, 20)"
	vm_prompt_disk_cache "none"
	vm_prompt_hostname "picohsm"
	vm_prompt_cpu_model "host"
	vm_prompt_cpu_cores "1"
	vm_prompt_ram "512"
	vm_prompt_bridge "vmbr0"
	vm_prompt_mac "$GEN_MAC"
	vm_prompt_vlan
	vm_prompt_mtu
	vm_prompt_keyboard
	vm_prompt_verbose "no"
	vm_prompt_start_vm "yes"
	if vm_confirm_advanced_settings "Ready to create a ${APP}?"; then
		echo -e "${CREATING}${BOLD}${DGN}Creating a ${APP} using the above advanced settings${CL}"
	else
		header_info
		echo -e "${ADVANCED}${BOLD}${RD}Using Advanced Settings${CL}"
		advanced_settings
	fi
}
vm_start_script "Use Default Settings?\n\nDefaults:\n• 2 CPU Cores\n• 2 GB RAM\n• 7 GB Disk" 13 58
VM_CLOUD_INIT="${VM_CLOUD_INIT:-yes}"
vm_prompt_cloud_init "ubuntu"
if [ "$USE_CLOUD_INIT" = "yes" ]; then
	CLOUDINIT_NETWORK_MODE="static"
	CLOUDINIT_IP="10.0.4.99/8"
	CLOUDINIT_GW="10.0.0.1"
	CLOUDINIT_DNS="10.0.1.1"
fi
if [ "$USE_CLOUD_INIT" != "yes" ]; then
	msg_warn "Without Cloud-Init this Ubuntu image gets no network configuration or credentials; configure them in the guest yourself."
fi
if [[ "$USE_CLOUD_INIT" == "yes" && "${CLOUDINIT_NETWORK_MODE:-dhcp}" == "static" && -z "${CLOUDINIT_SNIPPET_STORAGE:-}" ]] &&
	! pvesm status -content snippets 2> /dev/null | awk 'NR > 1 && $3 == "active" {found = 1} END {exit !found}'; then
	msg_error "A static IP needs a storage with 'snippets' content, and none is active"
	msg_warn "Enable Snippets under Datacenter > Storage on a directory storage, or choose DHCP"
	exit 1
fi
post_to_api_vm
vm_select_storage "$HN"
vm_define_disk_references 2
msg_info "Retrieving the URL for the ${APP} Disk Image"
UBUNTU_ARCH="$(vm_arch_resolve amd64 arm64)"
URL="https://cloud-images.ubuntu.com/releases/server/${UBUNTU_CODENAME}/release/ubuntu-${var_version}-server-cloudimg-${UBUNTU_ARCH}.img"
sleep 2
msg_ok "${CL}${BL}${URL}${CL}"
CACHE_FILE="$(vm_image_cache_path "$URL")"
vm_fetch_image "$URL" "$CACHE_FILE" --cache --min-bytes $((100 * 1024 * 1024)) || exit 115
FILE="$(basename "$CACHE_FILE")"
# Work on a copy: vm_prepare_cloud_image rewrites hostname and machine-id into
# the image, which would poison the cache for every later VM.
cp -f "$CACHE_FILE" "$FILE"
vm_prepare_cloud_image "$FILE" "$HN" || true
# if [[ "$USE_CLOUD_INIT" != "yes" ]]; then
vm_expand_image "$FILE" "$DISK_SIZE"
virt-df -h -a "$FILE"
# fi
cat > "$TEMP_DIR/proxy.toml" <<'PROXY_TOML'
[backend]
module = "/usr/lib/x86_64-linux-gnu/opensc-pkcs11.so"

[proxy]
max_contexts = 1
request_timeout_secs = 60
startup_timeout_secs = 30
shutdown_grace_secs = 30
backend_health_consecutive_failures = 3
max_concurrent_backend_calls = 100
max_blocking_threads = 256

[listener.remote]
bind = "0.0.0.0:7512"
auth = "mtls"
ca_cert = "/etc/pkcs11-proxy-ng/tls/ca.crt"
server_cert = "/etc/pkcs11-proxy-ng/tls/server.crt"
server_key = "/etc/pkcs11-proxy-ng/tls/server.key"
allow_insecure_tcp = false

[auth]
allow_all_authenticated = true
PROXY_TOML
cat > "$TEMP_DIR/pkcs11-proxy-ng.service" <<'PROXY_SERVICE'
[Unit]
Description=PicoHSM PKCS#11 Proxy
After=network-online.target pcscd.socket
Wants=network-online.target

[Service]
Type=simple`
User=root
Group=root
WorkingDirectory=/opt/pkcs11-proxy-ng
Environment=RUST_LOG=pkcs11_proxy_ng=info
Environment=LOG_FORMAT=plain
ExecStart=/opt/pkcs11-proxy-ng/bin/pkcs11-proxy-ng /etc/pkcs11-proxy-ng/proxy.toml
Restart=on-failure
RestartSec=5
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true
ProtectSystem=strict
ReadWritePaths=/etc/pkcs11-proxy-ng/tls

[Install]
WantedBy=multi-user.target
PROXY_SERVICE
virt-customize -a "$FILE" --network \
	--run-command 'apt-get update' \
	--install curl,ca-certificates,usbutils,pcscd,pcsc-tools,opensc,libccid,openssl \
	--run-command 'test "$(dpkg --print-architecture)" = amd64 || { echo "pkcs11-proxy-ng v0.3.1 bundle is x86_64 only" >&2; exit 1; }' \
	--run-command 'install -d -m 0755 /opt/pkcs11-proxy-ng /etc/pkcs11-proxy-ng/tls' \
	--run-command 'curl -fL --retry 3 -o /tmp/pkcs11-proxy-ng.tar.gz https://github.com/mingulov/pkcs11-proxy-ng/releases/download/v0.3.1/pkcs11-proxy-ng-v0.3.1-x86_64-unknown-linux-gnu.tar.gz && echo "7ada1520a9d5252598e5be04e2431937a9aaf6168f85b3c1ff5f0287f56b6d45  /tmp/pkcs11-proxy-ng.tar.gz" | sha256sum -c - && tar -xzf /tmp/pkcs11-proxy-ng.tar.gz -C /opt/pkcs11-proxy-ng --strip-components=1 && chmod 0755 /opt/pkcs11-proxy-ng/bin/pkcs11-proxy-ng' \
	--run-command 'install -d -m 0750 -o root -g root /etc/pkcs11-proxy-ng/tls && umask 077 && openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out /etc/pkcs11-proxy-ng/tls/ca.key && openssl req -x509 -new -key /etc/pkcs11-proxy-ng/tls/ca.key -sha256 -days 3650 -subj "/CN=PicoHSM Proxy CA" -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" -out /etc/pkcs11-proxy-ng/tls/ca.crt && openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out /etc/pkcs11-proxy-ng/tls/server.key && openssl req -new -key /etc/pkcs11-proxy-ng/tls/server.key -subj "/CN=10.0.4.99" -out /tmp/picohsm-server.csr && printf "%s\\n" "basicConstraints=critical,CA:FALSE" "keyUsage=critical,digitalSignature,keyAgreement" "subjectAltName=IP:10.0.4.99" "extendedKeyUsage=serverAuth" > /tmp/picohsm-server.ext && openssl x509 -req -in /tmp/picohsm-server.csr -CA /etc/pkcs11-proxy-ng/tls/ca.crt -CAkey /etc/pkcs11-proxy-ng/tls/ca.key -CAcreateserial -out /etc/pkcs11-proxy-ng/tls/server.crt -days 825 -sha256 -extfile /tmp/picohsm-server.ext && chmod 0600 /etc/pkcs11-proxy-ng/tls/*.key && chmod 0644 /etc/pkcs11-proxy-ng/tls/*.crt && rm -f /tmp/picohsm-server.csr /tmp/picohsm-server.ext /etc/pkcs11-proxy-ng/tls/ca.srl' \
	--upload "$TEMP_DIR/proxy.toml:/etc/pkcs11-proxy-ng/proxy.toml" \
	--upload "$TEMP_DIR/pkcs11-proxy-ng.service:/etc/systemd/system/pkcs11-proxy-ng.service" \
	--run-command 'chmod 0644 /etc/pkcs11-proxy-ng/proxy.toml /etc/systemd/system/pkcs11-proxy-ng.service && systemctl enable pcscd.socket pkcs11-proxy-ng.service'
vm_claim_vmid
msg_info "Creating a ${APP}"
qm create $VMID -agent 1${MACHINE} -tablet 0 -bios ovmf${CPU_TYPE} -cores $CORE_COUNT -memory $RAM_SIZE \
	-name $HN -tags community-script -net0 virtio,bridge=$BRG,macaddr=$MAC$VLAN$MTU -onboot 1 -ostype l26 -scsihw virtio-scsi-pci
vm_mark_created
vm_alloc_efi_disk "$DISK0"
vm_import_disk "$VMID" "$FILE" "$STORAGE" "$DISK_IMPORT_FORMAT"
qm set $VMID \
	-efidisk0 ${DISK0_REF}${FORMAT} \
	-scsi0 ${VM_IMPORTED_DISK},${DISK_CACHE}${THIN}size=${DISK_SIZE} \
	-boot order=scsi0 \
	-serial0 socket \
	-usb0 host=1050:0030 -cpu host > /dev/null
set_description
vm_resize_disk

vm_provision "$VMID"
if [[ "$USE_CLOUD_INIT" == "yes" && -n "${CLOUDINIT_SSH_KEYS:-}" ]]; then
	$STD qm set "$VMID" --sshkeys "$CLOUDINIT_SSH_KEYS"
fi
if [ "$USE_CLOUD_INIT" = "yes" ]; then
	if [[ "${CLOUDINIT_NETWORK_MODE:-dhcp}" == "static" ]]; then
		setup_cloud_init_network_no_rename \
			"$VMID" \
			"$MAC" \
			"$CLOUDINIT_IP" \
			"$CLOUDINIT_GW" \
			"${CLOUDINIT_DNS:-${CLOUDINIT_DNS_SERVERS:-1.1.1.1 8.8.8.8}}" \
			"${CLOUDINIT_SEARCH_DOMAIN:-local}"
	fi
fi
msg_ok "Created a ${APP} ${CL}${BL}(${HN})"
vm_start_vm "$APP"
vm_wait_for_ip 120 || true

if [ "$USE_CLOUD_INIT" = "yes" ] && declare -f display_cloud_init_info > /dev/null 2>&1; then
	display_cloud_init_info "$VMID" "$HN"
fi

vm_print_summary \
	"Ubuntu Release=${var_version} (${UBUNTU_CODENAME})" \
	"Cloud-Init=${USE_CLOUD_INIT}"
if [ "$USE_CLOUD_INIT" != "yes" ]; then
	vm_next_steps \
		"Configure guest networking and credentials manually from the VM console." \
		"The root filesystem was expanded offline where host tools allowed it."
fi

vm_finish
