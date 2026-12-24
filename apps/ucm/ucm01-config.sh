#!/usr/bin/env bash
# ucm01-specific initialization. Shared CA operations live in apps/lib/ucm.lib.

ucm01_config() {
	ucm_root_ca_init "$1" "$2"
}
