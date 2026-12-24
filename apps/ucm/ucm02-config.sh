#!/usr/bin/env bash
# UCM02 intermediate CA request configuration.

# CA fields, in order: common name, HSM-backed, HSM key label, key algorithm.
UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521"
)
UCM_INTERMEDIATE_CSR_FILE="/root/ucm/requests/ucm02-intermediate.csr.pem"

ucm_ca_ensure UCM_INTERMEDIATE_CA
ucm_ca_csr_prepare "$UCM_CA_ID" "${UCM_INTERMEDIATE_CA[0]}" "$UCM_INTERMEDIATE_CSR_FILE"
