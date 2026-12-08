# CSNG Function Standards

> **Status: Placeholder.** This document will define function contracts and organization.

## Scope

Define how functions expose operations, accept arguments, apply defaults, delegate to helpers, report outcomes, and compose into larger workflows.

## Topics to settle

- Public functions versus private implementation helpers.
- Required arguments versus optional arguments and parameter expansion (`$1`, `${1:-default}`, `${1:?message}`).
- Library defaults, per-call overrides, and local resolved values.
- Argument ordering and validation.
- Category dispatchers (for example, `pg_configure network ...`) versus separate public functions.
- When a dispatcher is useful and when a direct function is simpler.
- Helper placement and naming; Bash functions do not have true lexical local scope.
- Return codes and propagation (`|| return $?`).
- Avoiding unexpected shell-state changes from sourced libraries.

## Agreed examples

- A parent function may resolve optional arguments to defaults, then pass complete values to a private helper.
- A category dispatcher should select the operation before interpreting category-specific arguments.
- One operation can be a direct function; several related operations may justify a dispatcher.
- Private helpers should improve readability, not create unnecessary abstraction.
