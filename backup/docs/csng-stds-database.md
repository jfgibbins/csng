# CSNG Error-Handling Standards

> **Status: Placeholder.** Inspect existing CS and CSNG wrappers before defining a new error framework.

## Scope

Define how errors are identified, reported, preserved, propagated, and handled across libraries and installers.

## Topics to settle

- Existing Community Scripts and CSNG error conventions and wrapper return codes.
- When to preserve native exit codes and stderr versus map them to CSNG errors.
- Standardized conditions such as unsupported operation, not implemented, invalid argument, missing dependency, and operation failure.
- Centralized message formatting without discarding useful native diagnostics.
- Return-code contracts and propagation through nested functions.
- Expected errors versus unexpected command failures.
- Appropriate use and risks of `trap ERR`, `set -E`, `set -e`, and `set -u` in sourced libraries.
- Avoiding global traps or shell-option changes that interfere with the caller.

## Guiding principles

- Inspect what an existing wrapper or command actually returns before designing around it.
- Reuse useful native and Community Scripts status information where possible.
- Add context without hiding the original diagnostic.
- Distinguish a backend-incompatible operation from one that is merely not implemented yet.
