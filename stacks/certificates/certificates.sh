#!/usr/bin/env bash
set -Eeuo pipefail

hsm_vmid=490
root_ctid=491
intermediate_ctid=492
hsm_ip=10.0.4.90

# Build the PicoHSM VM and both UCM containers in parallel.
(
	unset COMMUNITY_SCRIPTS_URL
	export VM_UNATTENDED=1
	source "${CSNG_ROOT}/scripts/vm/picohsm.sh"
) &
hsm_pid=$!

("${CSNG_ROOT}/deploy" ucm01 ucm02) &
ct_pid=$!

status=0
wait "$hsm_pid" || status=1
wait "$ct_pid" || status=1
((status == 0)) || exit "$status"

command -v pct >/dev/null
command -v sha256sum >/dev/null

wait_for_ct() {
	local ctid="$1" attempt
	for ((attempt = 0; attempt < 120; attempt++)); do
		if [[ "$(pct status "$ctid" 2>/dev/null)" == "status: running" ]] &&
			pct exec "$ctid" -- getent group ucm >/dev/null 2>&1; then
			return 0
		fi
		sleep 2
	done
	echo "UCM container ${ctid} did not become ready" >&2
	return 1
}

install_client_psk() {
	local ctid="$1" identity="$2"
	local source_file="${CSNG_ROOT}/bootstrap/${identity}.psk"
	local target_file="/etc/stunnel/${identity}.psk"
	local expected actual module

	[[ -s "$source_file" ]] || {
		echo "Bootstrap PSK file is missing: ${source_file}" >&2
		return 1
	}
	grep -Eq "^${identity}:[[:xdigit:]]{64}$" <(tr -d '\r' < "$source_file") || {
		echo "Bootstrap PSK has an unexpected identity or format: ${source_file}" >&2
		return 1
	}

	pct exec "$ctid" -- install -d -m 0755 /etc/stunnel
	expected="$(sha256sum "$source_file" | awk '{print $1}')"

	# Preserve an existing key. Only provision it when the target is absent;
	# refuse to silently replace a different key.
	if pct exec "$ctid" -- test -s "$target_file"; then
		actual="$(pct exec "$ctid" -- sha256sum "$target_file" | awk '{print $1}')"
		[[ "$actual" == "$expected" ]] || {
			echo "Existing ${target_file} does not match ${source_file}; refusing to overwrite it." >&2
			return 1
		}
	else
		pct push "$ctid" "$source_file" "$target_file"
	fi

	pct exec "$ctid" -- chown root:root "$target_file"
	pct exec "$ctid" -- chmod 0600 "$target_file"
	pct exec "$ctid" -- systemctl restart stunnel@pkcs11-proxy.service
	pct exec "$ctid" -- systemctl restart ucm

	module="$(pct exec "$ctid" -- dpkg-query -L libpkcs11-proxy0 |
		awk '/\/libpkcs11-proxy\.so([.][0-9]+)*$/ && !found {print; found=1}')"
	[[ -n "$module" ]] || {
		echo "SUNET PKCS#11 proxy module not found in CT ${ctid}" >&2
		return 1
	}

	pct exec "$ctid" -- runuser -u ucm -- env \
		PKCS11_PROXY_SOCKET=tcp://127.0.0.1:2345 \
		pkcs11-tool --module "$module" --list-slots
}

wait_for_ct "$root_ctid"
wait_for_ct "$intermediate_ctid"

install_client_psk "$root_ctid" ucm-root
install_client_psk "$intermediate_ctid" ucm-intermediate

printf '%s\n' \
	"Certificate stack build and PicoHSM PKCS#11 provisioning completed." \
	"HSM VM: ${hsm_vmid} (${hsm_ip})" \
	"Root CA: ${root_ctid} (10.0.4.91)" \
	"Intermediate CA: ${intermediate_ctid} (10.0.4.92)"
