# Bash Coding Conventions

A consistent set of conventions for organizing, writing, and maintaining Bash scripts in CSNG.

## 1. Naming Conventions

Use consistent prefixes and suffixes to make variables immediately recognizable.

- Service-specific variables use uppercase service prefixes:
  - `CONSUL_*`
  - `OPENBAO_*`
  - `ACME_*`
- Use descriptive suffixes to indicate purpose:
  - `_ENABLED` — boolean-style configuration
  - `_CONFIG` — configuration paths or values
  - `_FILE` — file paths
  - `_DIR` — directory paths
  - `_ARGS` — command argument arrays
  - `_PACKAGES` — package arrays
- Function names use lowercase with underscores:
  - `consul_install`
  - `consul_configure`
  - `openbao_initialize`
- Private-by-convention helper functions nested inside use a leading underscore:
  - `_consul_prepare`
  - `_consul_install_prerequisites`


## 2. Configuration Defaults and Validation

Use Bash parameter expansion to define defaults and validate required configuration.

Required declarations
- `:?` — require a variable to be set and non-empty:
  ```bash
  : "${ORG_DOMAIN:?Must be configured}"
  ```
Default value declarations
- `:=` — assign a default when a variable is unset or empty:
  ```bash
  : "${CONSUL_CONFIG:=/etc/consul.d}"
  ```
Default empty declarations
- `:-` — provide a fallback value without assigning it to the source variable:
  ```bash
  : "${DATACENTER:-}"
  ```
- `:+` — expand an alternate value when a variable is set and non-empty.

Organize configuration into clear groups:

1. Required configuration - explicit
2. External default configuration - common options
3. Internal default configuration - not commonly changed
4. Runtime state, where applicable - calculated when using required, wrapped in function

Keep derived values distinct from user-overridable defaults. Use direct assignments when a value must always be derived from its source variables.

## 3. Quote Variable Expansions

Quote variable expansions by default to prevent word splitting and pathname expansion.

```bash
install -d "${CONSUL_CONFIG}"
chown consul:consul "${CONSUL_DATA}"
```

Use unquoted expansions only when intentional and safe, such as arithmetic contexts or specific shell syntax.

## 4. Use Arrays for Command Arguments

Use arrays when building commands with optional or variable arguments.

```bash
CONSUL_ARGS=(
    agent
    -config-dir="${CONSUL_CONFIG}"
    -data-dir="${CONSUL_DATA}"
)

consul "${CONSUL_ARGS[@]}"
```

Use `"${ARRAY[@]}"` to pass each element as a separate argument.

Avoid constructing command strings and passing them through `eval`.

## 5. Use `[[ ]]` for Conditions

Prefer Bash's `[[ ]]` conditional syntax over the older `[ ]` form.

```bash
if [[ -f "${CONSUL_HCL}" ]]; then
    consul_validate
fi
```

Use `case` for handling multiple possible values.

```bash
case "${CONSUL_LIFECYCLE}" in
    install)
        consul_install
        ;;
    upgrade)
        consul_upgrade
        ;;
    *)
        msg_error "Unsupported lifecycle: ${CONSUL_LIFECYCLE}"
        return 1
        ;;
esac
```

## 6. Declare Local Variables in Functions

Use `local` for function-specific variables to avoid unintentionally modifying global configuration.

```bash
consul_install() {
    local CONSUL_PREREQS=(
        curl
        jq
        openssl
    )

    pkg_install "${CONSUL_PREREQS[@]}"
}
```

Bash uses dynamic scoping for local variables: functions called by another function can access its local variables while that function remains active.

Prefer declaring a variable separately from assigning command output when preserving the command's exit status matters:

```bash
local RESULT
RESULT="$(some_command)"
```

## 7. Organize Functions Around Public Operations

Keep major service operations as clearly named functions.

For example:

- `consul_install`
- `consul_initialize`
- `consul_bootstrap`
- `consul_configure`
- `consul_verify`

Use a reference function as the service's main execution sequence:

```bash
consul_reference() {
    consul_install
    consul_initialize
    consul_bootstrap
    consul_configure
    consul_verify
}
```

The main script can then invoke a single entry point:

```bash
consul_reference
```

This makes the intended execution order easy to understand and maintain.

## 8. Keep Implementation Helpers Near Their Parent Function

Use nested helper function definitions when they belong exclusively to a particular operation and keeping them together improves readability.

```bash
consul_install() {

    _consul_install_prerequisites() {
        pkg_install curl jq openssl
    }

    _consul_prepare() {
        install -d -o consul -g consul "${CONSUL_DATA}"
    }

    _consul_install_prerequisites
    _consul_prepare
}
```

A leading underscore indicates private-by-convention status; it does not create actual function privacy or local function scope in Bash.

## 9. Prefer `printf` Over `echo`

Use `printf` for predictable output, especially when formatting variables or handling escape sequences.

```bash
printf 'Consul node: %s\n' "${CONSUL_NODE_NAME}"
```

Use existing project messaging functions where appropriate:

```bash
msg_info "Installing Consul"
msg_ok "Consul installed"
msg_error "Consul installation failed"
```

## 10. Handle Errors Explicitly

Do not assume every command succeeds.

Check important operations and return meaningful errors.

```bash
if ! consul validate -config-dir="${CONSUL_CONFIG}"; then
    msg_error "Consul configuration validation failed"
    return 1
fi
```

Use `set -e` carefully. It has exceptions and does not replace deliberate error handling for critical operations.

Use `trap` when cleanup or failure handling must happen automatically.

## 11. Use Standard Utilities for Filesystem Operations

Prefer purpose-built utilities over chains of manual commands.

- `install -d` — create directories with explicit ownership and permissions.
- `install -m` — install files with explicit permissions.
- `chown` — change ownership.
- `chmod` — change permissions.
- `getent` — query system account databases.
- `command -v` — check whether a command is available.
- `mktemp` — create temporary files or directories.
- `mapfile -t` — populate arrays from command output or input.

Example:

```bash
install -d -o root -g consul -m 0750 "${CONSUL_CONFIG}"
install -d -o consul -g consul -m 0750 "${CONSUL_DATA}"
```

## 12. Maintain Consistent Formatting and Section Hierarchy

Use consistent indentation, spacing, and section separators throughout service files.

### Major sections

Use three-line headers with equals signs:

```bash
# ==============================================================================
# CONSUL SERVICE DEFINITION
# ==============================================================================
```

### Subsections

Use three-line headers with hyphens:

```bash
# ------------------------------------------------------------------------------
# REQUIRED CONFIGURATION
# ------------------------------------------------------------------------------
```

### Private implementation blocks

Use a two-line header to distinguish implementation details:

```bash
# ==============================================================================
# PRIVATE: INSTALL PREREQUISITES
```

### Ordinary comments

Use a single comment line for explanations and smaller implementation details:

```bash
# Fix ownership on persistent mounts after reincarnation
```

Keep the hierarchy consistent:

1. Major section
2. Subsection
3. Private implementation block
4. Ordinary comments

Use blank lines to separate logical blocks, but avoid excessive whitespace. Keep related configuration and implementation together so the file can be read and navigated easily.