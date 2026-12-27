# Bash Main Function Architecture Patterns

These patterns describe how a main function organizes execution, delegates responsibility, selects procedures, and manages outcomes.

They are architectural patterns rather than mutually exclusive categories. A function may combine multiple patterns.

## 1. Sequential

Executes subordinate functions in a predetermined order. Each operation must complete successfully before the next begins.

```bash
pg_reference() {
    pg_initialize || return $?
    pg_install || return $?
    pg_configure || return $?
    pg_verify || return $?
}
```

**Characteristics:**
- Fixed execution order.
- Each operation has a defined position.
- Failure can terminate subsequent execution.
- The main function provides a single entry point for the complete procedure.

**Typical uses:** Installation workflows, initialization, service provisioning, and configuration sequences.

## 2. Conditional

Selects an execution path according to one or more conditions.

```bash
pg_install() {
    if [[ "${PG_REMOTE_ENABLE:-false}" == "true" ]]; then
        pg_install_remote || return $?
    else
        pg_install_local || return $?
    fi
}
```

**Characteristics:**
- Execution paths are selected by conditions.
- Each path can perform different operations.
- Paths may converge or terminate independently.
- The main function controls which procedure is executed.

**Typical uses:** Local versus remote installation, platform-specific procedures, optional features, and environment-specific configuration.

## 3. Dispatching

Selects and invokes a subordinate function based on an operation identifier or argument.

```bash
pg_info() {
    local category="${1:-}"

    case "$category" in
        version) pg_info_version ;;
        status)  pg_info_status ;;
        address) pg_info_address ;;
        *)
            msg_error "Unknown PostgreSQL information category: $category"
            return 2
            ;;
    esac
}
```

**Characteristics:**
- An identifier determines which operation executes.
- Each operation has an independently defined implementation.
- The main function provides a unified interface.
- Invalid identifiers can be rejected centrally.

**Typical uses:** Information interfaces, command dispatchers, administrative interfaces, and operation selectors.

## 4. Transactional

Manages an operation as a unit with defined success and failure outcomes, potentially including rollback.

```bash
pg_configure_transaction() {
    pg_configure_prepare || return $?

    if ! pg_configure_apply; then
        pg_configure_rollback
        return 1
    fi

    if ! pg_configure_verify; then
        pg_configure_rollback
        return 1
    fi

    pg_configure_commit
}
```

**Characteristics:**
- Establishes a defined operation boundary.
- Tracks successful and unsuccessful execution.
- Provides recovery or rollback procedures.
- Determines whether the complete operation succeeds or fails.

**Typical uses:** Configuration changes, database migrations, certificate replacement, and multi-step provisioning.

## 5. Fallback

Attempts a preferred procedure and delegates to an alternative when the preferred procedure fails or is unavailable.

```bash
pg_connect() {
    if pg_connect_socket; then
        return 0
    fi

    if pg_connect_remote; then
        return 0
    fi

    msg_error "Unable to connect to PostgreSQL"
    return 1
}
```

**Characteristics:**
- Establishes a preferred execution procedure.
- Attempts alternatives when the preferred procedure fails.
- Can support multiple fallback levels.
- Returns failure when all alternatives are exhausted.

**Typical uses:** Connection methods, package repositories, service discovery, and alternative installation sources.

## 6. Reconciliation

Compares desired state with actual state and delegates the necessary corrective operations.

```bash
pg_reconcile() {
    local current_version
    local required_version="${PG_VERSION}"

    current_version="$(pg_info version)" || return $?

    [[ "$current_version" == "$required_version" ]] && return 0

    pg_upgrade "$current_version" "$required_version" || return $?
    pg_verify
}
```

**Characteristics:**
- Establishes a desired state.
- Determines the current state.
- Identifies differences.
- Executes corrective procedures only when necessary.
- Can be designed to be idempotent.

**Typical uses:** Configuration management, service convergence, infrastructure provisioning, and version management.

## 7. Aggregation

Collects results from multiple independent subordinate functions and combines them into a consolidated result.

```bash
pg_info_all() {
    local version status address

    version="$(pg_info version)" || return $?
    status="$(pg_info status)" || return $?
    address="$(pg_info address)" || return $?

    printf -v PG_INFO_RESULT '%s|%s|%s' \
        "$version" "$status" "$address"

    return 0
}
```

**Characteristics:**
- Invokes multiple independent information sources.
- Collects their individual results.
- Combines results into a unified output.
- Can define whether individual failures terminate the operation.

**Typical uses:** Diagnostic reports, service inventories, system summaries, and health reporting.

## Pattern Summary

| Pattern | Primary organizing principle |
|---|---|
| Sequential | Execution order |
| Conditional | Condition-based selection |
| Dispatching | Operation selection |
| Transactional | Completion and recovery |
| Fallback | Failure-based alternative |
| Reconciliation | Desired versus actual state |
| Aggregation | Result collection |

## Pattern Combinations

These patterns are not mutually exclusive. A main function can exhibit multiple architectural characteristics.

Examples:

- Sequential delegator: executes subordinate functions in a fixed order.
- Conditional delegator: selects different procedures based on configuration or environment.
- Dispatching delegator: selects a subordinate function and transfers execution to it.
- Transactional sequential function: executes a defined sequence with rollback on failure.
- State-driven dispatcher: selects an operation based on the current state.
- Reconciliation delegator: determines required corrections and delegates their execution.
- Conditional fallback: attempts an alternative procedure when a preferred conditional path fails.

**Delegation** is a characteristic that can apply to any of these patterns, rather than a separate execution pattern.