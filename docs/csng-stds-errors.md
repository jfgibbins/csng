# CSNG Standards Index

This directory contains focused standards for the CSNG framework. Each document covers one subject so that only relevant guidance needs to be consulted for a task.

## Standards

| Document | Scope | Status |
|---|---|---|
| [Style](csng-stds-style.md) | Bash formatting, indentation, whitespace, comments, and editor folding | Initial draft |
| [Naming](csng-stds-naming.md) | Global, local, function, helper, and backend naming conventions | Placeholder |
| [Functions](csng-stds-functions.md) | Function interfaces, arguments, defaults, helpers, dispatchers, and return behavior | Placeholder |
| [Errors](csng-stds-errors.md) | Error identifiers, messages, native status preservation, propagation, and traps | Placeholder |
| [Libraries](csng-stds-libraries.md) | Library responsibilities, dependencies, sourcing, public interfaces, and shared helpers | Placeholder |
| [Database](csng-stds-database.md) | Generic database contract, backend capabilities, and database-specific implementations | Placeholder |
| [Testing](csng-stds-testing.md) | QA checks, prerequisite checks, verification, and test conventions | Placeholder |

## How to maintain these standards

- Treat the relevant focused document as the source of truth for its subject.
- Keep standards concise and avoid duplicating rules across documents.
- When a convention changes, update the relevant document and this index if its scope or status changes.
- Add a new document when a topic grows enough to deserve its own reference.
- Distinguish established conventions from proposals and examples that still need agreement.
- Use upstream Community Scripts documentation as reference material, not as an automatic requirement for CSNG.
