#!/usr/bin/env bash
# Shared ACME configuration for UCM01 and UCM02.
# UCM_ACME_EMAIL is supplied through /etc/ucm/ucm.env.

: "${UCM_ACME_ISSUER_URL:=https://ucm02.greywolfe.org}"
: "${UCM_ACME_WAIT_TIMEOUT:=600}"
: "${UCM_ACME_WAIT_INTERVAL:=5}"
: "${UCM_ACME_EMAIL:=}"

# Local ACME server defaults to X1. Per-domain entries select the issuer;
# separate DNS identifiers can be assigned to X1 and X2 for HA separation.
declare -gA UCM_ACME_SERVER=(
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[enabled]=true
	[require_eab]=true
)

# Exact local names only: auto-approval is scoped to these DNS identifiers.
# EAB credentials are separately restricted to the corresponding domain.
declare -gA UCM_ACME_DOMAIN_UCM01=(
	[domain]="ucm01.greywolfe.org"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[auto_approve]=true
)

declare -gA UCM_ACME_DOMAIN_UCM02=(
	[domain]="ucm02.greywolfe.org"
	[issuing_ca]="Greywolfe Intermediate CA X1"
	[auto_approve]=true
)

# Each UCM instance has its own ACME account and locally generated leaf key.
# The ACME client stores account keys and EAB secrets encrypted in its database.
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

declare -gA UCM_ACME_CLIENT_UCM02=(
	[label]="UCM02 HTTPS"
	[issuer_url]="$UCM_ACME_ISSUER_URL"
	[email]="$UCM_ACME_EMAIL"
	[account_key_algorithm]="ES256"
	[key_type]="EC-P256"
	[challenge_type]="http-01"
	[renewal_enabled]=true
	[renewal_days]=30
	[default]=true
)
