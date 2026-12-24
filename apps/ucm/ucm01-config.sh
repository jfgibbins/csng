#!/usr/bin/env bash
# Root CA initialization for ucm01. Sourced after API login and HSM synchronization.

ucm01_root_ca_init() {
	local base_url="$1" cookie_jar="$2"
	local keys cas key_id ca_id ca_detail payload common_name label

	keys="$(ucm_api_get "$base_url" "/hsm/keys" "$cookie_jar")" || return 1
	cas="$(ucm_api_get "$base_url" "/cas" "$cookie_jar")" || return 1

	for label in ca-root-signing-key-r1 ca-root-signing-key-r2; do
		case "$label" in
			ca-root-signing-key-r1) common_name="${UCM_ROOT_CA_R1_COMMON_NAME:-Root CA R1}" ;;
			ca-root-signing-key-r2) common_name="${UCM_ROOT_CA_R2_COMMON_NAME:-Root CA R2}" ;;
		esac

		key_id="$(jq -r --arg label "$label" 'first(.data[]? | select(.label == $label) | .id) // empty' <<< "$keys")"
		[[ -n "$key_id" ]] || {
			msg_error "PicoHSM signing key not found in UCM: $label"
			return 1
		}

		ca_id="$(jq -r --arg name "$common_name" 'first(.data[]? | select(.is_root == true and .common_name == $name) | .id) // empty' <<< "$cas")"
		if [[ -n "$ca_id" ]]; then
			ca_detail="$(ucm_api_get "$base_url" "/cas/$ca_id" "$cookie_jar")" || return 1
			jq -e --argjson key_id "$key_id" '.data.is_root == true and ((.data.hsm_key_id // .data.key_id) == $key_id)' <<< "$ca_detail" >/dev/null || {
				msg_error "Existing root CA '$common_name' is not associated with expected HSM key $label; refusing to modify it"
				return 1
			}
			msg_ok "Verified existing root CA: $common_name (ID $ca_id)"
			continue
		fi

		payload="$(jq -cn --arg name "$common_name" --argjson key_id "$key_id" '{commonName:$name,type:"root",hsm_key_id:$key_id}')"
		ca_detail="$(ucm_api_post "$base_url" "/cas" "$cookie_jar" "$payload")" || {
			msg_error "Could not create root CA: $common_name"
			return 1
		}
		ca_id="$(jq -r '.data.id // empty' <<< "$ca_detail")"
		[[ -n "$ca_id" ]] || {
			msg_error "UCM did not return the ID for root CA: $common_name"
			return 1
		}
		ca_detail="$(ucm_api_get "$base_url" "/cas/$ca_id" "$cookie_jar")" || return 1
		jq -e --argjson key_id "$key_id" '.data.is_root == true and ((.data.hsm_key_id // .data.key_id) == $key_id) and (.data.certificate != null)' <<< "$ca_detail" >/dev/null || {
			msg_error "Created root CA '$common_name' did not pass certificate/key association verification"
			return 1
		}
		msg_ok "Created and verified root CA: $common_name (ID $ca_id)"
	done
}
