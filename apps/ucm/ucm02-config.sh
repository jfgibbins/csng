#!/usr/bin/env bash
# UCM02 intermediate CA request and issuance configuration.

# CA fields, in order: common name, HSM-backed, HSM key label,
# HSM key algorithm, validity years, named URLs, delegated responder name,
# parent root CA common name, issued certificate validity days, CSR file,
# alternate root CA common name used to cross-sign this intermediate.
UCM_INTERMEDIATE_CA=(
	"Greywolfe Intermediate CA X1" true "Greywolfe Intermediate CA X1" "EC-P521" 10 true "x1.ocsp.greywolfe.gw" "Greywolfe Root CA R1" 3650 "/root/ucm/requests/ucm02-intermediate-x1.csr.pem" "Greywolfe Root CA R2"
	"Greywolfe Intermediate CA X2" true "Greywolfe Intermediate CA X2" "EC-P521" 10 true "x2.ocsp.greywolfe.gw" "Greywolfe Root CA R2" 3650 "/root/ucm/requests/ucm02-intermediate-x2.csr.pem" "Greywolfe Root CA R1"
)

# UCM01 holds the parent root CAs; UCM_URL is the UCM02 target instance.
UCM_INTERMEDIATE_ISSUER_URL="https://ucm01.greywolfe.gw"

# Import both parent roots onto UCM02 and bind their existing PicoHSM keys.
UCM_ROOT_CA_IMPORTS=(
	"Greywolfe Root CA R1" "Greywolfe Root CA R1"
	"Greywolfe Root CA R2" "Greywolfe Root CA R2"
)
UCM_ROOT_CA_IMPORTS_DONE=false

for ((i = 0; i < ${#UCM_INTERMEDIATE_CA[@]}; i += 11)); do
	ucm_ca_ensure UCM_INTERMEDIATE_CA "$UCM_URL" "$i"
	ca_id="$UCM_CA_ID"

	if [[ "$UCM_ROOT_CA_IMPORTS_DONE" != true ]]; then
		UCM_ROOT_CA_IMPORTS_DONE=true
		for ((j = 0; j < ${#UCM_ROOT_CA_IMPORTS[@]}; j += 2)); do
			if ! ucm_ca_import_from_instance "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL" \
				"${UCM_ROOT_CA_IMPORTS[j]}" "${UCM_ROOT_CA_IMPORTS[j + 1]}"; then
				UCM_ROOT_CA_IMPORTS_DONE=false
			fi
		done
	fi

	ucm_ca_csr_prepare "$UCM_URL" "$ca_id" "${UCM_INTERMEDIATE_CA[i]}" "${UCM_INTERMEDIATE_CA[i + 9]}"
	ucm_ca_external_issue UCM_INTERMEDIATE_CA "$i" "$UCM_URL" "$UCM_INTERMEDIATE_ISSUER_URL"
	if [[ "$UCM_ROOT_CA_IMPORTS_DONE" == true ]]; then
		ucm_ca_cross_sign_ensure "$UCM_URL" "${UCM_INTERMEDIATE_CA[i + 10]}" "${UCM_INTERMEDIATE_CA[i]}"
	fi

	ucm_ca_cdp_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_configure "$UCM_URL" "$ca_id"
	ucm_ca_crl_publish "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_configure "$UCM_URL" "$ca_id"
	ucm_ca_aia_configure "$UCM_URL" "$ca_id"
	ucm_ca_ocsp_delegator_ensure "$UCM_URL" "$ca_id" "${UCM_INTERMEDIATE_CA[i + 6]}"
done
