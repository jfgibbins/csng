#!/usr/bin/env bash
set -Eeuo pipefail

stack_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cert_dir="${stack_dir}/certs"
mkdir -p "${cert_dir}"
chmod 0700 "${cert_dir}"

hsm_vmid=490
root_ctid=491
intermediate_ctid=492
hsm_ip=10.0.4.90

# Build the HSM VM separately: deploy's Community Scripts URL override is
# scoped to its own source operation and must not leak into this VM build.
(
	unset COMMUNITY_SCRIPTS_URL
	export VM_UNATTENDED=1
	source "${CSNG_ROOT}/scripts/vm/picohsm-proxy-ng.sh"
) &
hsm_pid=$!

# deploy is the parent for the two parallel CT builds.
("${CSNG_ROOT}/deploy" ucm-root ucm-intermediate) &
ct_pid=$!

status=0
wait "$hsm_pid" || status=1
wait "$ct_pid" || status=1
((status == 0)) || exit "$status"

command -v openssl >/dev/null
command -v qm >/dev/null
command -v pct >/dev/null
command -v base64 >/dev/null

# Keep the OTPKI broker mTLS CA and identities in the stack's shared certs
# directory. The CA signing key remains on the Proxmox host.
ca_key="${cert_dir}/otpki-ca.key"
ca_cert="${cert_dir}/otpki-ca.crt"
server_key="${cert_dir}/otpki-server.key"
server_cert="${cert_dir}/otpki-server.crt"

if [[ ! -s "$ca_key" || ! -s "$ca_cert" ]]; then
	openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$ca_key"
	openssl req -x509 -new -key "$ca_key" -sha256 -days 3650 \
		-subj "/CN=OTPKI PicoHSM Broker mTLS CA" \
		-addext "basicConstraints=critical,CA:TRUE" \
		-addext "keyUsage=critical,keyCertSign,cRLSign" \
		-out "$ca_cert"
fi

issue_identity() {
	local name="$1" cn="$2" eku="$3" san="$4"
	local key="${cert_dir}/${name}.key"
	local cert="${cert_dir}/${name}.crt"
	local csr ext

	if [[ -s "$key" && -s "$cert" ]] &&
		openssl verify -CAfile "$ca_cert" -purpose sslclient "$cert" >/dev/null 2>&1 &&
		openssl x509 -in "$cert" -noout -subject | grep -Fq "CN=${cn}" &&
		cmp -s <(openssl pkey -in "$key" -pubout 2>/dev/null) \
			<(openssl x509 -in "$cert" -pubkey -noout 2>/dev/null); then
		return 0
	fi

	# Preserve an existing identity key, but never reuse a certificate that
	# is expired, has the wrong issuer/identity, or does not match that key.
	rm -f "$cert"
	csr="$(mktemp "${cert_dir}/${name}.XXXXXX.csr")"
	ext="$(mktemp "${cert_dir}/${name}.XXXXXX.ext")"
	if [[ ! -s "$key" ]]; then
		openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$key"
	fi
	openssl req -new -key "$key" -subj "/CN=${cn}" -out "$csr"
	{
		printf '%s\n' "basicConstraints=critical,CA:FALSE"
		printf '%s\n' "keyUsage=critical,digitalSignature"
		printf '%s\n' "extendedKeyUsage=${eku}"
		[[ -n "$san" ]] && printf '%s\n' "subjectAltName=${san}"
	} >"$ext"
	openssl x509 -req -in "$csr" -CA "$ca_cert" -CAkey "$ca_key" \
		-CAcreateserial -out "$cert" -days 825 -sha256 -extfile "$ext"
	rm -f "$csr" "$ext"
}

issue_identity otpki-server picohsm serverAuth "IP:${hsm_ip}"
issue_identity root-ca-client root-ca clientAuth ""
issue_identity intermediate-ca-client intermediate-ca clientAuth ""

server_key="${cert_dir}/otpki-server.key"
server_cert="${cert_dir}/otpki-server.crt"

chmod 0600 "$ca_key" "$server_key" \
	"${cert_dir}/root-ca-client.key" \
	"${cert_dir}/intermediate-ca-client.key"
chmod 0644 "$ca_cert" "$server_cert" \
	"${cert_dir}/root-ca-client.crt" \
	"${cert_dir}/intermediate-ca-client.crt"

wait_for_vm_agent() {
	local attempt
	for ((attempt = 0; attempt < 120; attempt++)); do
		if qm agent "$hsm_vmid" ping >/dev/null 2>&1; then
			return 0
		fi
		sleep 2
	done
	echo "QEMU guest agent did not become ready on VM ${hsm_vmid}" >&2
	return 1
}

guest_install_file() {
	local source_file="$1" target_file="$2" mode="$3"
	local payload
	payload="$(base64 -w0 "$source_file")"
	qm guest exec "$hsm_vmid" --synchronous 1 -- bash -lc \
		"install -d -m 0750 -o pkcs11-proxy -g pkcs11-proxy /etc/pkcs11-proxy/tls; printf '%s' '$payload' | base64 -d > '$target_file'; chmod '$mode' '$target_file'"
}

wait_for_vm_agent
guest_install_file "$ca_cert" /etc/pkcs11-proxy/tls/ca.crt 0644
guest_install_file "$server_cert" /etc/pkcs11-proxy/tls/server.crt 0644
guest_install_file "$server_key" /etc/pkcs11-proxy/tls/server.key 0640
qm guest exec "$hsm_vmid" --synchronous 1 -- chown pkcs11-proxy:pkcs11-proxy /etc/pkcs11-proxy/tls/server.key
qm guest exec "$hsm_vmid" --synchronous 1 -- rm -f /etc/pkcs11-proxy/tls/ca.key /etc/pkcs11-proxy/tls/ca.srl
qm guest exec "$hsm_vmid" --synchronous 1 -- systemctl enable --now pkcs11-proxy.service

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

install_client_identity() {
	local ctid="$1" identity="$2" file
	pct exec "$ctid" -- install -d -m 0750 -o root -g ucm /etc/pkcs11-proxy/tls
	for file in otpki-ca.crt "${identity}.crt" "${identity}.key"; do
		pct push "$ctid" "${cert_dir}/${file}" "/tmp/${file}"
	done
	pct exec "$ctid" -- install -o root -g root -m 0644 \
		/tmp/otpki-ca.crt /etc/pkcs11-proxy/tls/ca.crt
	pct exec "$ctid" -- install -o root -g ucm -m 0644 \
		"/tmp/${identity}.crt" /etc/pkcs11-proxy/tls/client.crt
	pct exec "$ctid" -- install -o root -g ucm -m 0640 \
		"/tmp/${identity}.key" /etc/pkcs11-proxy/tls/client.key
	pct exec "$ctid" -- rm -f \
		/tmp/otpki-ca.crt "/tmp/${identity}.crt" "/tmp/${identity}.key"
	pct exec "$ctid" -- systemctl restart ucm
	pct exec "$ctid" -- runuser -u ucm -- env \
		PKCS11_CLIENT_CONFIG=/etc/pkcs11-proxy/client.yaml \
		pkcs11-tool --module /usr/local/lib/pkcs11-proxy-ng/libpkcs11_proxy_ng_shim.so --list-slots
}

wait_for_ct "$root_ctid"
wait_for_ct "$intermediate_ctid"
install_client_identity "$root_ctid" root-ca-client
install_client_identity "$intermediate_ctid" intermediate-ca-client

printf '%s\n' \
	"Certificate stack build and mTLS identity provisioning completed." \
	"Artifacts retained in: ${cert_dir}" \
	"HSM VM: ${hsm_vmid} (${hsm_ip})" \
	"Root CA: ${root_ctid} (10.0.4.91)" \
	"Intermediate CA: ${intermediate_ctid} (10.0.4.92)"
