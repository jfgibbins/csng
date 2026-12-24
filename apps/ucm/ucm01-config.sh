#!/usr/bin/env bash
# UCM01 root CA publication, revocation, and ACME client configuration.

# UCM01 issues its own HTTPS certificate from its local root CA.
declare -gA UCM_HTTPS_CERTIFICATE_UCM01=(
	[domain]="ucm01.greywolfe.gw"
	[issuing_ca]="Greywolfe Root CA R1"
	[issuing_ca_type]="root"
	[key_type]="EC-P256"
	[validity_days]=365
	[description]="UCM01 HTTPS"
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

# Issue and bind UCM01's HTTPS certificate locally; UCM renews this
# UCM-managed certificate through its built-in manual-source scheduler.
ucm_https_certificate_ensure "$UCM_URL" UCM_HTTPS_CERTIFICATE_UCM01
