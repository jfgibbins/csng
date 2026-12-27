# CSNG Library Standards

> **Status: Placeholder.** This document will define library boundaries and integration conventions.

## Scope

Define what belongs in shared libraries, application/backend libraries, installers, and host-side provisioning scripts.

## Topics to settle

- Library responsibilities and separation of concerns.
- Sourcing order and dependency declarations.
- Public interfaces and private implementation helpers.
- Global variables exposed by a library and their initialization behavior.
- Avoiding unwanted shell-option, trap, working-directory, or environment changes when sourced.
- Reuse of existing Community Scripts functions rather than duplicating them.
- Host-side provisioning versus CT-side installation and configuration.
- How applications declare integration needs (for example, reverse-proxy routes) while infrastructure libraries implement them.
- Documentation and inventory generation for functions, dependencies, and interfaces.

## Guiding principles

- Keep installers focused on deployment orchestration.
- Keep reusable operations in the library that owns the responsibility.
- Do not create abstractions before there is a real repeated need.
- Do not modify upstream Community Scripts core helpers when a CSNG extension can provide the required behavior.
