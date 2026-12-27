#!/usr/bin/env bash
# Deploy and configure the Greywolfe PKI stack.
#
# PicoHSM is completed first so both UCM instances can discover its keys during
# their initial provider synchronization. UCM01 is then configured before
# UCM02, because UCM02's intermediate CAs are issued by UCM01's root CAs.

set -euo pipefail

source "${CSNG_APP_LIB_DIR}/http.lib"
source "${CSNG_APP_LIB_DIR}/ucm.lib"

HTTP_TLS_MODE=insecure
UCM_CA_WAIT_TIMEOUT=300
UCM_CA_WAIT_INTERVAL=10

pki_configure_ca_ucm01() {
	local UCM_URL="https://ucm01.greywolfe.gw"
	local ca_id

	msg_info "Configuring UCM01 root CAs"
	ucm_api_login "$UCM_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD"

	# UCM01 owns the two self-signed root CAs.
	declare -gA UCM_HTTPS_CERTIFICATE_UCM01=(
		[domain]="ucm01.greywolfe.gw"
		[issuing_ca]="Greywolfe Root CA R1"
		[issuing_ca_type]="root"
		[key_type]="EC"
		[key_size]="384"
		[validity_seconds]=172800
	)

	# CA fields: common name, HSM-backed, HSM key label, key algorithm,
	# validity years, named URLs, delegated responder name.
	UCM_ROOT_CA_R1=(
		"Greywolfe Root CA R1" true "Greywolfe Root CA R1" "EC-P521" 30 true "r1.ocsp.greywolfe.gw"
	)
	UCM_ROOT_CA_R2=(
		"Greywolfe Root CA R2" true "Greywolfe Root CA R2" "EC-P521" 30 true "r2.ocsp.greywolfe.gw"
	)

	# Greywolfe Root CA R1.
	ucm_root_ca_ensure UCM_ROOT_CA_R1
	ca_id="$UCM_CA_ID"
	ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R1

	# Greywolfe Root CA R2.
	ucm_root_ca_ensure UCM_ROOT_CA_R2
	ca_id="$UCM_CA_ID"
	ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R2

	# UCM manages this API-issued certificate and its automatic renewal.
	ucm_https_certificate_ensure "$UCM_URL" UCM_HTTPS_CERTIFICATE_UCM01
	msg_ok "UCM01 PKI configuration completed"
}

pki_configure_ca_ucm02() {
	local UCM_URL="https://ucm02.greywolfe.gw"
	local ca_id

	msg_info "UCM02: authenticate API session"
	ucm_api_login "$UCM_URL" "$CSNG_ADMIN_USERNAME" "$CSNG_ADMIN_LONG_PASSWORD"
	msg_ok "UCM02 API session authenticated"

	# UCM02 issues its own HTTPS certificate from its local X1 intermediate.
	declare -gA UCM_HTTPS_CERTIFICATE_UCM02=(
		[domain]="ucm02.greywolfe.gw"
		[issuing_ca]="Greywolfe Intermediate CA X1"
		[issuing_ca_type]="intermediate"
		[key_type]="EC"
		[key_size]="384"
		[validity_seconds]=172800
	)

	# CA fields: common name, HSM-backed, HSM key label, key algorithm,
	# validity years, named URLs, delegated responder name.
	UCM_INTERMEDIATE_X1=(
		"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw"
	)
	UCM_INTERMEDIATE_X2=(
		"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw"
	)

	# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
	local UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

	# Prepare both intermediate keys and CSRs locally before issuing either.
	msg_info "UCM02: ensure intermediate X1 key and CA"
	ucm_ca_ensure UCM_INTERMEDIATE_X1 "$UCM_URL"
	msg_ok "UCM02: intermediate X1 key and CA ready"
	msg_info "UCM02: prepare intermediate X1 CSR"
	ucm_ca_csr_prepare_ensure "$UCM_URL" "$UCM_CA_ID" UCM_INTERMEDIATE_X1
	msg_ok "UCM02: intermediate X1 CSR ready"

	msg_info "UCM02: ensure intermediate X2 key and CA"
	ucm_ca_ensure UCM_INTERMEDIATE_X2 "$UCM_URL"
	msg_ok "UCM02: intermediate X2 key and CA ready"
	msg_info "UCM02: prepare intermediate X2 CSR"
	ucm_ca_csr_prepare_ensure "$UCM_URL" "$UCM_CA_ID" UCM_INTERMEDIATE_X2
	msg_ok "UCM02: intermediate X2 CSR ready"

	# Issue X1 from R1.
	ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X1" intermediate
	ca_id="$UCM_CA_ID"
	msg_info "UCM02: import issuer Root R1"
	ucm_ca_import_from_instance_ensure "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R1"
	msg_ok "UCM02: issuer Root R1 imported"
	msg_info "UCM02: issue intermediate X1 from Root R1"
	ucm_ca_external_issue_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"
	msg_ok "UCM02: intermediate X1 issued from Root R1"
	ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1

	# Issue X2 from R2.
	ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X2" intermediate
	ca_id="$UCM_CA_ID"
	msg_info "UCM02: import issuer Root R2"
	ucm_ca_import_from_instance_ensure "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R2"
	msg_ok "UCM02: issuer Root R2 imported"
	msg_info "UCM02: issue intermediate X2 from Root R2"
	ucm_ca_external_issue_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"
	msg_ok "UCM02: intermediate X2 issued from Root R2"
	ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
	ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2

	# Cross-sign only after both primary intermediate certificates are installed.
	ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X1" intermediate
	ca_id="$UCM_CA_ID"
	msg_info "UCM02: cross-sign intermediate X1 with Root R2"
	ucm_ca_cross_sign_between_instances_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"
	msg_ok "UCM02: intermediate X1 cross-signature ready"

	ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X2" intermediate
	ca_id="$UCM_CA_ID"
	msg_info "UCM02: cross-sign intermediate X2 with Root R1"
	ucm_ca_cross_sign_between_instances_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"
	msg_ok "UCM02: intermediate X2 cross-signature ready"

	# UCM manages this API-issued certificate and its automatic renewal.
	msg_info "UCM02: reconcile HTTPS certificate"
	ucm_https_certificate_ensure "$UCM_URL" UCM_HTTPS_CERTIFICATE_UCM02
	msg_ok "UCM02: HTTPS certificate reconciled"

	msg_ok "UCM02 PKI configuration completed"
}

pki_configure_ssh_host_ca() {
	local UCM_URL="${1:-https://ucm02.greywolfe.gw}"
	local -A UCM_SSH_CA_POLICY=(
		[allowed_principals]=""
		[allow_any_principal]="true"
	)
	local -A UCM_SSH_HOST_CA=(
		[description]="Greywolfe SSH CA H1"
		[hsm_key_label]="Greywolfe SSH CA H1"
		[type]="host"
		[key_algorithm]="EC-P521"
		[key_size]="521"
	)
	msg_info "UCM02: ensure SSH host CA"
	ucm_ssh_ca_ensure "$UCM_URL" UCM_SSH_HOST_CA UCM_SSH_CA_POLICY
}
pki_configure_ssh_user_ca() {
	local UCM_URL="${1:-https://ucm02.greywolfe.gw}"
	local -A UCM_SSH_CA_POLICY=(
		[allowed_principals]=""
		[allow_any_principal]="true"
	)
	local -A UCM_SSH_USER_CA=(
		[description]="Greywolfe SSH CA U1"
		[hsm_key_label]="Greywolfe SSH CA U1"
		[type]="user"
		[key_algorithm]="EC-P521"
		[key_size]="521"
	)
	msg_info "UCM02: ensure SSH user CA"
	ucm_ssh_ca_ensure "$UCM_URL" UCM_SSH_USER_CA UCM_SSH_CA_POLICY
}
# Optional reset and deployment are selected by -sR / -sD in deploy.
if [[ "$var_stack_reset" == "true" ]]; then
	# bash "${CSNG_SCRIPTS_ROOT}/utils/reset_container.sh" picohsm
	bash "${CSNG_SCRIPTS_ROOT}/utils/reset_container.sh" ucm01 ucm02
fi

if [[ "$var_stack_deploy" == "true" ]]; then
	# Build sequentially: UCM provisioning depends on PicoHSM being ready,
	# and UCM02 configuration depends on UCM01's root CAs.
	# "${CSNG_SCRIPTS_ROOT}/deploy" picohsm
	"${CSNG_SCRIPTS_ROOT}/deploy" ucm01 ucm02
fi

pki_configure_ca_ucm01

pki_configure_ca_ucm02

pki_configure_ssh_host_ca

pki_configure_ssh_user_ca

# Publish the friendly-named root certificates to the systems that already
# exist when this stack is deployed. Later guests receive them through CSNG.
pki_publish_root_certificates() {
	local cert_dir cert_name ca_id encoded guest_result guest_command
	local root ctid
	local -a roots=(
		"1:Greywolfe Root CA R1.crt"
		"2:Greywolfe Root CA R2.crt"
	)
	local -a cert_names=(
		"Greywolfe Root CA R1.crt"
		"Greywolfe Root CA R2.crt"
	)

	msg_info "Publishing Greywolfe root certificates to PKI infrastructure"
	cert_dir="$(mktemp -d)"

	# UCM publishes PEM-encoded certificates anonymously at /ca/<CA ID>.pem.
	for root in "${roots[@]}"; do
		IFS=: read -r ca_id cert_name <<< "$root"
		if ! curl -fsS "http://ucm01.greywolfe.gw/ca/$ca_id.pem" -o "$cert_dir/$cert_name" ||
			! grep -q -- "-----BEGIN CERTIFICATE-----" "$cert_dir/$cert_name"; then
			rm -rf "$cert_dir"
			msg_error "Could not download public root certificate: $cert_name"
		fi
	done

	# Proxmox host.
	if ! install -D -m 0644 "$cert_dir/Greywolfe Root CA R1.crt" "/usr/local/share/ca-certificates/Greywolfe Root CA R1.crt" ||
		! install -D -m 0644 "$cert_dir/Greywolfe Root CA R2.crt" "/usr/local/share/ca-certificates/Greywolfe Root CA R2.crt" ||
		! $STD update-ca-certificates; then
		rm -rf "$cert_dir"
		msg_error "Could not install Greywolfe root certificates on Proxmox"
	fi

	# PicoHSM VM (VMID 490).
	for cert_name in "${cert_names[@]}"; do
		encoded="$(base64 -w0 "$cert_dir/$cert_name")"
		guest_command="install -d -m 0755 /usr/local/share/ca-certificates/greywolfe && printf '%s' '$encoded' | base64 -d > '/usr/local/share/ca-certificates/greywolfe/$cert_name' && chmod 0644 '/usr/local/share/ca-certificates/greywolfe/$cert_name' && update-ca-certificates >/dev/null 2>&1"
		if ! guest_result="$(qm guest exec 490 -- /bin/bash -c "$guest_command")" ||
			[[ "$(jq -r '."exitcode" // 1' <<< "$guest_result")" != 0 ]]; then
			rm -rf "$cert_dir"
			msg_error "Could not install $cert_name on PicoHSM VM 490"
		fi
	done

	# UCM root and intermediate containers.
	for ctid in 491 492; do
		if ! pct exec "$ctid" -- install -d -m 0755 /usr/local/share/ca-certificates/greywolfe; then
			rm -rf "$cert_dir"
			msg_error "Could not prepare CA trust directory in CT $ctid"
		fi
		for cert_name in "${cert_names[@]}"; do
			if ! pct push "$ctid" "$cert_dir/$cert_name" "/usr/local/share/ca-certificates/greywolfe/$cert_name"; then
				rm -rf "$cert_dir"
				msg_error "Could not install $cert_name in CT $ctid"
			fi
		done
		if ! $STD pct exec "$ctid" -- update-ca-certificates; then
			rm -rf "$cert_dir"
			msg_error "Could not update CA trust in CT $ctid"
		fi
	done

	rm -rf "$cert_dir"
	msg_ok "Greywolfe root certificates installed on Proxmox, PicoHSM, UCM01, and UCM02"
}

pki_publish_root_certificates

# Enroll the PKI infrastructure only after H1/U1 exist and the guests trust
# the UCM HTTPS certificates. Their first builds skipped enrollment.
declare -A PKI_PICOHSM_GUEST=(
	[target_type]="vm"
	[target_id]="490"
	[hostname]="picohsm"
)
declare -A PKI_UCM01_GUEST=(
	[target_type]="ct"
	[target_id]="491"
	[hostname]="ucm01"
	[principals]="ucm01,ucm01.greywolfe.gw"
)
declare -A PKI_UCM02_GUEST=(
	[target_type]="ct"
	[target_id]="492"
	[hostname]="ucm02"
	[principals]="ucm02,ucm02.greywolfe.gw"
)
csng_pki_guest_setup PKI_PICOHSM_GUEST
csng_pki_guest_setup PKI_UCM01_GUEST
csng_pki_guest_setup PKI_UCM02_GUEST


msg_ok "Greywolfe PKI stack deployment completed"
