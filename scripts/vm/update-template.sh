#!/usr/bin/env bash
# Refresh the shared Ubuntu cloud image in Proxmox import storage used by CSNG VM scripts.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
CSNG_SCRIPTS_ROOT="${CSNG_SCRIPTS_ROOT:-$(cd -- "${SCRIPT_DIR}/../.." && pwd -P)}"

if [[ -z "${CSNG_SCRIPTS_VM_DIR:-}" ]]; then
  source "${CSNG_SCRIPTS_ROOT}/vars/csng.env"
fi

COMMUNITY_SCRIPTS_CORE_URL="${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}"
source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL}/pve/vm-core.func")
load_functions

APP="Ubuntu Template Update"
APP_TYPE="vm"
NSAPP="ubuntu-vm-template"
VM_UNATTENDED=1

# Defaults match the Ubuntu image currently used by the CSNG VM scripts.
var_os="${VM_TEMPLATE_OS:-ubuntu}"
var_version="${VM_TEMPLATE_VERSION:-26.10}"
DISK_SIZE="${VM_TEMPLATE_DISK_SIZE:-8G}"
UBUNTU_CODENAME="${OS_CODENAME[${var_os}:${var_version}]:-}"

[[ "$var_os" == "ubuntu" ]] || {
  msg_error "Unsupported template OS: ${var_os}"
  exit 1
}
[[ -n "$UBUNTU_CODENAME" ]] || {
  msg_error "No Ubuntu codename is configured for version ${var_version} in vars/csng.env."
  exit 1
}

set -e
TEMPLATE_ACTIVE_MSG_INFO=""
_TEMPLATE_PREVIOUS_EXIT_TRAP="$(trap -p EXIT || true)"
trap 'template_update_cleanup' EXIT

template_msg_info() {
  TEMPLATE_ACTIVE_MSG_INFO="$1"
  msg_info "$1"
}

template_msg_ok() {
  msg_ok "$1"
  TEMPLATE_ACTIVE_MSG_INFO=""
}

template_update_cleanup() {
  local rc=$?
  if ((rc != 0)) && [[ -n "$TEMPLATE_ACTIVE_MSG_INFO" ]]; then
    msg_error "Failed: ${TEMPLATE_ACTIVE_MSG_INFO}"
    TEMPLATE_ACTIVE_MSG_INFO=""
  fi
  if [[ -n "${TEMP_DIR:-}" && -d "$TEMP_DIR" ]]; then
    rm -rf "$TEMP_DIR"
  fi
  if [[ -n "$_TEMPLATE_PREVIOUS_EXIT_TRAP" ]]; then
    eval "set -- ${_TEMPLATE_PREVIOUS_EXIT_TRAP#trap -- }"
    eval "$1"
  fi
  return "$rc"
}

check_root
pve_check

vm_ensure_virt_customize
for tool in virt-customize virt-resize virt-filesystems qemu-img; do
  command -v "$tool" >/dev/null 2>&1 || {
    msg_error "Required tool is unavailable: $tool"
    exit 1
  }
done

# The deploy operation is dynamically scoped by run_bootstrap:
#   -t / template: create the prepared image only when it does not exist.
#   -u / update:   reuse the existing prepared image and apply package updates.
# An update with no existing image bootstraps it once from Ubuntu.
VM_IMAGE_CACHE_DIR="${VM_IMAGE_CACHE_DIR:-/prox/images/import}"
export VM_IMAGE_CACHE_DIR
URL="https://cloud-images.ubuntu.com/releases/server/${UBUNTU_CODENAME}/release/ubuntu-${var_version}-server-cloudimg-$(vm_arch_resolve amd64 arm64).img"
CACHE_FILE="$(vm_image_cache_path "$URL")"
CACHE_DIR="$(dirname "$CACHE_FILE")"
CACHE_NAME="$(basename "$CACHE_FILE")"
MODE="${var_method:-template}"

mkdir -p "$CACHE_DIR"

if [[ "$MODE" == "template" && -s "$CACHE_FILE" ]]; then
  msg_ok "Ubuntu ${var_version} template already exists: ${CACHE_FILE}"
  return 0
fi

TEMP_DIR="$(mktemp -d "${CACHE_DIR}/.template-update.XXXXXX")"
WORK_FILE="${TEMP_DIR}/${CACHE_NAME}"

if [[ "$MODE" == "update" && -s "$CACHE_FILE" ]]; then
  template_msg_info "Preparing existing Ubuntu ${var_version} image for update"
  cp --reflink=auto "$CACHE_FILE" "$WORK_FILE"
  template_msg_ok "Reusing existing Ubuntu ${var_version} image"
else
  template_msg_info "Downloading Ubuntu ${var_version} cloud image"
  vm_fetch_image "$URL" "$WORK_FILE" --min-bytes 100000000
  template_msg_ok "Downloaded Ubuntu ${var_version} cloud image"

  template_msg_info "Expanding image to ${DISK_SIZE}"
  vm_expand_image "$WORK_FILE" "$DISK_SIZE"
  template_msg_ok "Expanded image to ${DISK_SIZE}"
fi

template_msg_info "Updating Ubuntu packages and cleaning generic image state"
virt-customize -q -a "$WORK_FILE" \
  --run-command 'set -e
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get -y full-upgrade
    apt-get clean
    rm -rf /var/lib/apt/lists/*
    if command -v cloud-init >/dev/null 2>&1; then
      cloud-init clean --logs --machine-id
    fi
    rm -f /etc/ssh/ssh_host_*
    truncate -s 0 /etc/machine-id
    rm -f /var/lib/dbus/machine-id'
template_msg_ok "Updated Ubuntu packages and cleaned generic image state"

template_msg_info "Validating updated image"
qemu-img check "$WORK_FILE" >/dev/null
virt-filesystems --filesystems --long --csv -a "$WORK_FILE" >/dev/null
template_msg_ok "Validated updated image"

# Replace the shared import image only after download, expansion, upgrade, and checks pass.
mv -f "$WORK_FILE" "$CACHE_FILE"
rm -f "${CACHE_FILE}.keep"

template_msg_ok "Updated Ubuntu import image: ${CACHE_FILE}"
