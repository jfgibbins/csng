
#!/usr/bin/env bash
# ==============================================================================
# region SERVICE DEFINITION
# ==============================================================================

# ------------------------------------------------------------------------------
# REQUIRED CONFIGURATION
# ------------------------------------------------------------------------------

example_initialize() {
	: "${EXAMPLE_USER:?Must be configured}"
	: "${EXAMPLE_PASS:?Must be configured}"
}

# ------------------------------------------------------------------------------
# EXTERNAL DEFAULT CONFIGURATION
# ------------------------------------------------------------------------------

: "${EXAMPLE_REMOTE_ENABLE:=0}"
: "${EXAMPLE_SERVER_ADDRESS:=localhost}"
: "${EXAMPLE_LISTEN_ADDRESS:=*}"
: "${EXAMPLE_ALLOWED_NETWORK:=10.0.0.0/8}"

((${#EXAMPLE_SERVICE_USER[@]})) || \
	EXAMPLE_SERVICE_USER=(example 1100 "Example service account")

# ------------------------------------------------------------------------------
# INTERNAL DEFAULT CONFIGURATION
# ------------------------------------------------------------------------------

: "${EXAMPLE_SERVICE:=example}"
: "${EXAMPLE_PORT:=8080}"
: "${EXAMPLE_VERSION:=1}"

# ------------------------------------------------------------------------------
# RUNTIME STATE
# ------------------------------------------------------------------------------

# Guard against double-sourcing
[[ -n "${_EXAMPLE_SERVICE_LOADED:-}" ]] && return 0
_EXAMPLE_SERVICE_LOADED=1

# ------------------------------------------------------------------------------
# REFERENCE
# ------------------------------------------------------------------------------

example_reference() {
	example_initialize
	example_install
	example_configure "test"
	example_service
	example_verify "test"
}

# endregion
# ==============================================================================

# ==============================================================================
# region FUNCTION DEFINITION
# ==============================================================================

# ------------------------------------------------------------------------------
# Installation
# ------------------------------------------------------------------------------

example_install() {
	local _example_install_packages=(
		example-package
	)

	_example_install_prereqs() {
		create_service_account "${EXAMPLE_SERVICE_USER[@]}"
	}

	_example_install_prep() {
		mkdir -p /etc/example
	}

	msg_info "Installing Example packages"
		_example_install_prereqs
		_example_install_prep
		$STD pkg_install "${_example_install_packages[@]}"
		command -v example >/dev/null || {
			msg_error "Example binary was not installed"
			return 1
		}
	msg_ok "Example packages installed"
}

example_upgrade() {
	msg_info "Upgrading Example packages"
		$STD pkg_upgrade
	msg_ok "Example packages upgraded"
}

# ------------------------------------------------------------------------------
# Configuration
# ------------------------------------------------------------------------------

example_configure() {
	local category="${1:-}"
	[[ -n "$category" ]] || {
		msg_error "Missing Example configuration category"
		return 127
	}
	shift

	# --------------------------------------------------------------------------
	# Network configuration
	_example_configure_network() {
		msg_info "Configuring Example network access"

		# Apply configuration
		# ...

		msg_ok "Example network configuration applied"
	}

	# --------------------------------------------------------------------------
	# Category dispatch
	case "$category" in
		network) _example_configure_network "$@" ;;
		# authentication) ;;
		# server) ;;
		# logging) ;;
		*) function_not_implemented "${FUNCNAME[0]} $category"; return $? ;;
	esac
}

# ------------------------------------------------------------------------------
# Database / Resource Management
# ------------------------------------------------------------------------------

example_database() {
	local category="${1:-}"
	[[ -n "$category" ]] || {
		msg_error "Missing Example database category"
		return 127
	}
	shift

	# --------------------------------------------------------------------------
	# Create resource
	_example_database_create() {
		local name="${1:-}"

		[[ -n "$name" ]] || {
			msg_error "Missing resource name"
			return 2
		}

		msg_info "Creating Example resource: ${name}"

		# Implementation
		# ...

		msg_ok "Example resource created: ${name}"
	}

	# --------------------------------------------------------------------------
	# Category dispatch
	case "$category" in
		create) _example_database_create "$@" ;;
		# drop) ;;
		# exists) ;;
		# list) ;;
		*) function_not_implemented "${FUNCNAME[0]} $category"; return $? ;;
	esac
}

# ------------------------------------------------------------------------------
# Service-Specific Operations
# ------------------------------------------------------------------------------

example_credentials() {
	# Recover or generate credentials
	# ...
	:
}

example_service_config() {
	# Generate or preserve service configuration
	# ...
	:
}

example_service() {
	# Enable, configure, and start the service
	# ...
	:
}

# ------------------------------------------------------------------------------
# Verification
# ------------------------------------------------------------------------------

example_verify() {
	local category="${1:-}"
	[[ -n "$category" ]] || {
		msg_error "Missing Example verification category"
		return 127
	}
	shift

	# --------------------------------------------------------------------------
	# Connectivity check
	_example_verify_connection() {
		# Verify listener
		# ...

		msg_ok "Example connection verified"
	}

	# --------------------------------------------------------------------------
	# Authentication check
	_example_verify_authentication() {
		# Verify credentials
		# ...

		msg_ok "Example authentication verified"
	}

	# --------------------------------------------------------------------------
	# Category dispatch
	case "$category" in
		connection)     _example_verify_connection "$@" ;;
		authentication) _example_verify_authentication "$@" ;;
		*) function_not_implemented "${FUNCNAME[0]} $category"; return $? ;;
	esac
}

# endregion
# ==============================================================================

# ==============================================================================
# region INTERNAL HELPERS
# ==============================================================================

# Private implementation helpers used by the service functions.
# Prefix private helpers with _example_.

# _example_helper() {
# 	:
# }

# endregion
# ==============================================================================

# ==============================================================================
# region API CALLS
# ==============================================================================

# Public reusable operations exposed by this service.
# Keep service-specific orchestration out of reusable API functions.

# example_api() {
# 	:
# }

# endregion
# ==============================================================================

# ==============================================================================
# region NOTES/DOCS
# ==============================================================================

# Document:
# - Service dependencies
# - Configuration requirements
# - Supported operations
# - External integration requirements
# - Known limitations

# endregion
# ==============================================================================
