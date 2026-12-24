#!/usr/bin/env bash
# UCM01 root CA publication, revocation, and ACME client configuration.

# ACME issuer and readiness defaults.
: "${UCM_ACME_ISSUER_URL:=https://ucm02.greywolfe.org}"
: "${UCM_ACME_WAIT_TIMEOUT:=600}"
: "${UCM_ACME_WAIT_INTERVAL:=5}"
: "${UCM_ACME_EMAIL:=}"

# UCM01's local ACME identity and permitted certificate domain.
declare -gA UCM_ACME_DOMAIN_UCM01=(
	[domain]="ucm01.greywolfe.org"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[auto_approve]=true
)

declare -gA UCM_ACME_CLIENT_UCM01=(
	[label]="UCM01 HTTPS"
	[issuer_url]="$UCM_ACME_ISSUER_URL"
	[email]="$UCM_ACME_EMAIL"
	[account_key_algorithm]="ES256"
	[key_type]="EC-P256"
	[challenge_type]="http-01"
	[renewal_enabled]=true
	[renewal_days]=30
	[default]=true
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
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R1

# Greywolfe Root CA R2.
ucm_root_ca_ensure UCM_ROOT_CA_R2
ca_id="$UCM_CA_ID"
ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_configure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish "$UCM_URL" "$ca_id"
ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
ucm_ca_aia_configure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_ROOT_CA_R2

# Enroll and bind UCM01's HTTPS certificate through UCM02's ACME server.
ucm_acme_https_certificate_ensure "$UCM_URL" UCM_ACME_CLIENT_UCM01 UCM_ACME_DOMAIN_UCM01
