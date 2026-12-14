#!/usr/bin/env bash

stack_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
mkdir -p "${stack_dir}/certs"

# Build the VM in an isolated subshell so deploy's local Community Scripts
# URL override cannot leak into the VM installer.
(
	unset COMMUNITY_SCRIPTS_URL
	source "${CSNG_ROOT}/scripts/vm/picohsm-proxy-ng.sh"
) &
hsm_pid=$!

# deploy already supports parallel app builds; keep it in a child process.
("${CSNG_ROOT}/deploy" ucm-root ucm-intermediate) &
ct_pid=$!

status=0
wait "$hsm_pid" || status=1
wait "$ct_pid" || status=1

exit "$status"
