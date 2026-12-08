# Application Build Principles

## 1. Research before implementation

Do not begin an application installer by translating a Dockerfile or guessing how the service starts. First establish the application's actual runtime contract from authoritative upstream documentation, release assets, package metadata, and source where necessary.

For each application, establish:

- Canonical project identity, supported release, and target architecture.
- Supported operating systems and required runtime versions.
- Build-time dependencies versus dependencies needed after installation.
- The actual executable or entry point, invocation arguments, environment, and working directory.
- Whether upstream packages provide a suitable systemd unit and service account.
- Required ports, bind addresses, protocols, and startup/readiness behavior.
- Configuration, persistent data, cache, temporary, and log locations.
- Database engine and version expectations, including whether the default is embedded or server-managed.
- Initialization, migration, upgrade, and first-run behavior.
- A meaningful local health check or API endpoint that proves the service is usable.

Record uncertainty rather than filling gaps with assumptions. Verify any detail that affects installation, security, persistence, or runtime behavior.

## 2. Native installation is the target

Applications are installed and managed natively inside their LXC environments:

- Prefer supported OS packages when they provide the required version and behavior.
- Otherwise use the upstream release artifact or documented native installation method.
- Run the application as its intended unprivileged service account where supported.
- Manage long-running processes with systemd.
- Do not introduce Docker, Compose, or s6 to reproduce an upstream container image.

An upstream Dockerfile can be useful evidence about runtime versions, packages, environment variables, arguments, paths, and startup ordering. It describes the upstream container, not a native installation recipe and not proof that the same layout is appropriate inside an LXC.

Keep build-only tools out of the final runtime environment unless the application needs them after installation.

## 3. Keep the installer structure proportional to the application

Do not force every application into a fixed collection of installer, config, init, and systemd files. A single `*-install.sh` is appropriate when the remaining pieces would be trivial or add ceremony rather than clarity. Split configuration, initialization, or unit files out when doing so makes ownership and behavior easier to understand or maintain.

Keep the application source/build tree distinct from the files intended for deployment into the container. Under the project's config-file convention, deployable system configuration is staged beneath the app's `config/etc/` tree; do not copy the entire app directory into the LXC as a payload.

## 4. Prefer the simplest correct service definition

Use an upstream package-provided systemd unit when it correctly handles the executable, service identity, paths, startup, and restart behavior. Create a custom unit only when the supplied unit is absent or unsuitable.

A custom unit should define the executable, working directory, service identity, required environment, restart policy, and genuine startup ordering. Do not add dependencies merely because another service happens to be installed in the same stack; express only real runtime dependencies.

A running process is not automatically a healthy application. Validate the service's actual readiness or local API behavior.

## 5. Keep configuration responsibilities distinct

Treat configuration as three different concerns:

1. **Static file configuration** — files that can be rendered or installed before the application starts.
2. **Runtime-generated configuration/state** — files or values created or changed by the application while it runs, including migrations and generated secrets.
3. **Application/API configuration** — settings that must be applied through the application's own API or first-run interface after it is initialized.

Do not force API-managed settings into static files, or overwrite application-generated state as though it were a template. Apply each setting through the mechanism that owns it, and respect first-run initialization order.

Keep configuration deployment, service-unit deployment, and runtime/API initialization logically distinct even when a small installer combines them in one file. The code structure should fit the application's actual complexity.

## 6. Preserve existing system configuration by default

APT/dpkg installation should be noninteractive. When a package upgrade encounters a locally modified conffile, the default policy is to keep the existing file (`confold`) rather than silently replace it. Replace or migrate an existing configuration only when the application upgrade explicitly requires it and the installer handles that change deliberately.

Do not assume a config file is disposable simply because a package provides a new default. Distinguish package-owned defaults from administrator-managed configuration and application-generated state.

## 7. Shared mechanisms versus application behavior

Put genuinely reusable mechanics in shared CSNG libraries. Keep application-specific installation and configuration decisions in that application's installer or configuration.

Do not create a generic abstraction for behavior that only one application has. Conversely, do not copy the same low-level mechanism into multiple installers when a shared, well-defined helper is appropriate.

An installer should make its sequence understandable: establish prerequisites, install the application/runtime, configure its service identity and filesystem, deploy static configuration, enable/start the service, initialize API-managed settings where required, then validate readiness. Adjust the sequence to the application's real initialization requirements.

## 8. Installation and acceptance checks

A successful package installation or active systemd unit is only an intermediate result. Validate the application at the level that matters:

- Required packages and runtime are present at supported versions.
- The expected executable and service unit exist.
- The service is enabled and running under the intended account.
- Required paths are writable by the service and persistent paths resolve to the intended storage.
- The service listens on the expected address and port.
- A local health check or authenticated API request succeeds, where available.
- Required database connectivity and schema initialization succeed.
- Configuration survives a service restart and persistent state remains in the intended location.
- Logs and diagnostics are available through the intended service logging path.

Use checks that distinguish a missing executable, failed service, unavailable socket, failed health endpoint, and failed application initialization. Avoid collapsing all failures into one generic message when the original status or diagnostic can be preserved.

## 9. Change discipline

When upstream behavior is unclear, inspect the actual release package, service unit, documentation, or source. Do not infer behavior from a function name, image label, or old audit alone.

When an application changes versions, re-check runtime requirements, service behavior, configuration format, migrations, and health checks. Treat version-specific findings as version-specific until verified against the newer release.
