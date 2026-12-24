#!/usr/bin/env bash
# UCM02 intermediate CA request, issuance, ACME server, and client configuration.

# ACME server defaults to X1; domain entries independently select their issuer.
declare -gA UCM_ACME_SERVER=(
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[enabled]=true
	[require_eab]=true
)

# Local ACME domains are explicitly authorized and mapped to an issuing CA.
declare -gA UCM_ACME_DOMAIN_UCM01=(
	[domain]="ucm01.greywolfe.gw"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[auto_approve]=true
)

declare -gA UCM_ACME_DOMAIN_UCM02=(
	[domain]="ucm02.greywolfe.gw"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[auto_approve]=true
)

# UCM02 issues its own HTTPS certificate from its local X1 intermediate.
declare -gA UCM_HTTPS_CERTIFICATE_UCM02=(
	[domain]="ucm02.greywolfe.gw"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[issuing_ca_type]="intermediate"
	[key_type]="EC-P256"
	[validity_days]=365
	[description]="UCM02 HTTPS"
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
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

# Prepare both intermediate keys and CSRs locally before waiting on UCM01.
# This lets UCM02 do its independent CA work while UCM01 is still building roots.
ucm_ca_ensure UCM_INTERMEDIATE_X1 "$UCM_URL"
ucm_ca_csr_prepare_ensure "$UCM_URL" "$UCM_CA_ID" UCM_INTERMEDIATE_X1

ucm_ca_ensure UCM_INTERMEDIATE_X2 "$UCM_URL"
ucm_ca_csr_prepare_ensure "$UCM_URL" "$UCM_CA_ID" UCM_INTERMEDIATE_X2

# Issue X1 from R1 once that specific root is ready on UCM01.
ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X1" intermediate
ca_id="$UCM_CA_ID"
ucm_ca_import_from_instance_ensure "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R1"
ucm_ca_external_issue_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1

# Issue X2 from R2 once that specific root is ready on UCM01.
ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X2" intermediate
ca_id="$UCM_CA_ID"
ucm_ca_import_from_instance_ensure "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" "Greywolfe Root CA R2"
ucm_ca_external_issue_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"
ucm_ca_cdp_ensure "$UCM_URL" "$ca_id"
ucm_ca_crl_ensure "$UCM_URL" "$ca_id"
ucm_ca_crl_publish_ensure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_ensure "$UCM_URL" "$ca_id"
ucm_ca_aia_ensure "$UCM_URL" "$ca_id"
ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2

# Cross-sign only after both primary intermediate certificates are installed.
ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X1" intermediate
ca_id="$UCM_CA_ID"
ucm_ca_cross_sign_between_instances_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X1 "Greywolfe Root CA R2" "$UCM_INTERMEDIATE_ISSUER_URL"

ucm_ca_find "$UCM_URL" "Greywolfe Intermediate CA X2" intermediate
ca_id="$UCM_CA_ID"
ucm_ca_cross_sign_between_instances_ensure "$UCM_URL" "$ca_id" UCM_INTERMEDIATE_X2 "Greywolfe Root CA R1" "$UCM_INTERMEDIATE_ISSUER_URL"

# Configure UCM02's local ACME server after its issuing intermediates exist.
ucm_acme_server_ensure "$UCM_URL" UCM_ACME_SERVER
ucm_acme_local_domain_ensure "$UCM_URL" UCM_ACME_DOMAIN_UCM01
ucm_acme_local_domain_ensure "$UCM_URL" UCM_ACME_DOMAIN_UCM02

# Issue and bind UCM02's HTTPS certificate locally. Its ACME server remains
# available for other clients; UCM renews this certificate natively.
ucm_https_certificate_ensure "$UCM_URL" UCM_HTTPS_CERTIFICATE_UCM02
