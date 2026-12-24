#!/usr/bin/env bash
# ucm01 root CA publication and revocation configuration.

# Root CA fields, in order: common name, HSM key label, create key,
# key algorithm, validity years, named URLs, delegated responder name.
UCM_ROOT_CA_ARGS=(
	"Greywolfe Root CA R1" "Greywolfe Root CA R1" false "EC-P521" 30 true "ocsp-r1.greywolfe.gw"
	"Greywolfe Root CA R2" "Greywolfe Root CA R2" false "EC-P521" 30 true "ocsp-r2.greywolfe.gw"
)

ucm_ocsp_configure "$UCM_URL"
ucm_root_ca_ensure UCM_ROOT_CA_ARGS
