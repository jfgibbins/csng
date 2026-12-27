# Deployment, Container, and Template Lifecycle

This document describes how `deploy` orchestrates `normal`, `update`, `template`, and `clone` operations across `lib/cs_help.lib`, `lib/ct_help.lib`, `lib/pct_help.lib`, and `lib/tpl_help.lib`.

---

## 1. Entry Point: `deploy`

`deploy` parses each positional `<app>` together with the active option flag at that position (`deploy:112-133`):

| Flag | `method` / `var_method` | Script search directories |
| :--- | :--- | :--- |
| *(none)* | `normal` | `scripts/boot/ct`, `scripts/ct` |
| `-r`, `--repo` | `normal` (`method=repo`) | *(none locally; uses Community Scripts fallback)* |
| `-u`, `--update` | `update` | `scripts/tpl/ct` |
| `-t`, `--template` | `template` | `scripts/tpl/ct` |
| `-c`, `--clone` | `clone` | `scripts/tpl/ct` |

### Script Resolution (`deploy:29-71`)
1. **Exact match**: Searches the method's local directories (`-maxdepth 1 -iname "${app}.sh"`).
2. **Community Scripts fallback (`normal` / `repo`)**: If no local match is found, fetches `https://raw.githubusercontent.com/community-scripts/ProxmoxVE/main/ct/${app}.sh`.
3. **Pattern fallback (`update` / `clone` / `template`)**: If no local match is found, splits `<app>` on `-` (`IFS=- read -r var_os var_build var_version <<< "$app"`):
   - `var_build` in `""`, `gold`, `dotnet`, `nodejs`, `go`, `uv` → `scripts/tpl/ct/update.sh`
   - Any other `var_build` → `scripts/tpl/ct/${var_os}-${var_build}.sh`
4. **Library loading (`deploy:74-79`)**: Sources Community Scripts `core/build.func`, then sources all non-`_`-prefixed files in `lib/*.{lib,func}` (including `cs_help.lib`, `ct_help.lib`, `pct_help.lib`, `tpl_help.lib`).
5. **Execution (`deploy:83-91`, `149-181`)**: Runs a single app in the current shell, or multiple apps in parallel subshells collecting per-PID logs.

---

## 2. Script Initialization & Footer (`cs_help.lib` & `ct_help.lib`)

A typical script (e.g. `scripts/tpl/ct/update.sh`) executes:

1. **`ct_os`** (`lib/ct_help.lib:11-50`):
   - Resolves `ver="latest"` via `OS_LATEST_VERSION[$os]` and `codename` via `OS_CODENAME["$os:$ver"]`.
   - Sets `var_os`, `var_version`, `var_build`, `APP` (if unset), and `var_hostname="${APP//_/-}"`:
     - `build=""` → `var_os="$os"`, `var_version="$ver"`, `APP="${APP:-${os}-${ver}}"`
     - `build="gold"` → `var_os="$os"`, `var_version="$ver"`, `APP="${APP:-${os}-${codename}-${build}}"`
     - `build` in `dotnet|nodejs|go|uv` → `var_os="${os}_${codename}"`, `var_version="gold"`, `APP="${APP:-${os}-${codename}-${build}}"`
     - Other `build` → `var_os="${os}_${codename}"`, `var_version="$build"`, `APP="${APP:-${os}-${codename}-${build}}"`
2. **`cs_script_header`** (`lib/cs_help.lib:37-43`):
   - Defaults `APP` from the caller script name if still unset, then calls `header_info`, `variables` (which derives `NSAPP` and `HN` from `APP`), `color`, and `catch_errors`.
3. **`ct_tag`** (`lib/ct_help.lib:66-82`):
   - Deduplicates and appends tags to `var_tags`, and also appends to `TAGS` if `TAGS` is already non-empty (post-`start()`).
4. **`cs_script_footer`** (`lib/cs_help.lib:45-65`):
   - Calls `mode=${mode:-userdefaults} start` (Community Scripts setup).
   - Calls `build_container` (wrapped by `pct_help.lib`).
   - Runs post-build actions based on `var_method`:
     - `clone`: `sysprep_lxc` inside container → `pct stop "$CTID"` → `pct template "$CTID"`.
     - `template` | `update`: `sysprep_lxc` inside container → `tpl_template_export "$CTID" "$(tpl_template_name)"`.
   - Calls `description` and prints completion status.

---

## 3. Container Build & Lifecycle (`pct_help.lib`)

`pct_help.lib` wraps two Community Scripts functions via `csng_wrap_function`: `build_container` and `_pct_create`.

### Helpers
- **`pct_reserve_ctid <start_id>`** (`lib/pct_help.lib:1-18`): Iterates from `<start_id>` using `get_valid_container_id`, acquires an exclusive non-blocking lock `/run/lock/csng-ctid-<id>.lock` (`flock -n`), verifies `validate_container_id`, and sets `CT_ID=$id` (consumed by `cs_original_build_container`).
- **`_pct_find_named <type>`** (`lib/pct_help.lib:67-92`): Scans `/etc/pve/lxc/*.conf` where `hostname == $NSAPP`:
  - `image`: `template` is empty or `0`, and CTID is in `800–899`.
  - `clone`: `template` is `1` (any CTID).

### `build_container` Mode Flows (`lib/pct_help.lib:380-554`)

```
build_container
 ├── var_method == "update"
 │    ├── _pct_find_named image found?
 │    │    ├── YES → CTID="${matches[0]}", var_ct_exists=1, start CT, _pct_update, return 0
 │    │    └── NO  → set var_method="template" and fall through
 ├── var_method == "template"
 │    └── remove all _pct_find_named image CTs → pct_reserve_ctid 800 → ct_tag "template" → cs_original_build_container
 ├── var_method == "clone"
 │    └── prune obsolete unreferenced _pct_find_named clone CTs (keep ZFS-dependent & newest on non-target storage)
 │        → var_linked_clone=0 → pct_reserve_ctid 900 → ct_tag "clone" → cs_original_build_container
 ├── normal & -z "$var_ctid"
 │    └── pct_reserve_ctid 100
 └── normal & -n "$var_ctid"
      └── remove any CT with id == var_ctid or hostname == NSAPP

(if var_method == "normal", after CTID reservation/cleanup)
 └── scan /etc/pve/lxc/*.conf for template: 1 matching expected_hostname
      (base: "${os_base}-${var_version}", build: "${os_base}-${codename}-${var_build}")
      → prefer target_storage (newest ctime), fallback to newest ctime on other storage
      → set var_linked_clone_source & var_linked_clone=1 (or leave unset for OS archive)
      → cs_original_build_container
```

#### Condition Details per Mode
1. **`update`**:
   - Reuses an existing `800–899` non-template builder container if one matches `$NSAPP`.
   - Starts it if stopped, waits up to 10s for DNS (`deb.debian.org` / `dl-cdn.alpinelinux.org`), and runs `_pct_update_cmd` via `pct exec` (`_pct_update`, lines 33–45).
   - Skips `cs_original_build_container` and returns directly to `cs_script_footer`, which runs `sysprep_lxc` and `tpl_template_export`.
   - If no `800–899` builder exists, switches `var_method="template"` and builds a fresh one.
2. **`template`**:
   - Destroys (`pct stop` + `pct destroy --purge 1`) any existing `800–899` image containers matching `$NSAPP`.
   - Reserves a CTID starting at `800`, adds the `template` tag, and delegates creation to `cs_original_build_container`.
   - `cs_script_footer` then runs `sysprep_lxc` and exports the archive via `tpl_template_export`.
3. **`clone`** (`lib/pct_help.lib:426-498`):
   - Finds all `template: 1` containers matching `$NSAPP`.
   - Resolves each container's storage (`_pct_clone_storage`), ZFS dataset (`_pct_volume_dataset`), and ZFS creation timestamp (`_pct_clone_creation`).
   - Retains any `template: 1` that still has dependent ZFS clones (`_pct_zfs_origin_in_use`), plus the newest `template: 1` on each non-target storage; removes older/obsolete unreferenced ones (`_pct_remove`).
   - Sets `var_linked_clone=0` and `var_linked_clone_source=""`, reserves a CTID starting at `900`, adds the `clone` tag, and delegates to `cs_original_build_container` (building fresh from the downloaded OS archive).
   - `cs_script_footer` then runs `sysprep_lxc`, stops the CT, and converts it with `pct template "$CTID"`.
4. **`normal`** (`lib/pct_help.lib:499-574`):
   - If `var_ctid` is unset: reserves a CTID starting at `700` (independent instances, no hostname cleanup).
   - If `var_ctid` is set: removes any existing container with `id == $var_ctid` or `hostname == $NSAPP`, keeping the requested `var_ctid`.
   - Then scans `/etc/pve/lxc/*.conf` for `template: 1` containers matching `expected_hostname` (`${os_base}-${var_version}` when `var_build` is empty, or `${os_base}-${codename}-${var_build}` when `var_build` is set), parses `meta` `ctime`, prefers the newest match on `target_storage` (`var_container_storage` / `CONTAINER_STORAGE`) or falls back to the newest match on another storage (updating `var_container_storage`), and sets `var_linked_clone_source` and `var_linked_clone=1` if found.
   - Delegates to `cs_original_build_container`.

### `_pct_create` & `_pct_clone` (`lib/pct_help.lib:147-377`)
1. **`_pct_create`**:
   - Appends `-ostype unmanaged` when `var_os == "openwrt"`.
   - Appends `${BIND_MOUNT_ARGS[@]}`.
   - Strips the upstream `community-script` tag from `--tags` / `-tags` (removing the flag entirely if no other tags remain).
   - Logs arguments to `/dev/tty` if `DEBUG_PCT=1`.
   - Calls `_pct_clone "${pct_args[@]}"` when `var_linked_clone == 1`, or `cs_original_pct_create "${pct_args[@]}"` otherwise.
   - *(Note: lines 175–182 also currently call `_pct_clone` with no arguments when `var_method == "normal"`, which will fail `_pct_clone`'s required `$1` parameter check unless guarded.)*
2. **`_pct_clone`**:
   - Verifies `$var_linked_clone_source` has `template: 1`.
   - Parses `pct create` arguments, extracting `-rootfs`, `-unprivileged`, `-password`, and forwarding all other options into `set_args`.
   - Enforces matching `unprivileged` mode and matching rootfs storage against the source template.
   - Runs `pct clone "$source" "$ctid"`, strips the inherited `clone` tag, applies `set_args` via `pct set`, sets root password via `pct mount` + `chroot ... /usr/sbin/chpasswd`, and resizes rootfs (`pct resize`) if the requested size is larger than the source (rejecting shrinks).

---

## 4. Template Resolution, Sysprep & Export (`tpl_help.lib`)

### Template Resolution (`tpl_resolve_template`, `lib/tpl_help.lib:283-326`)
1. Returns immediately if `TEMPLATE` is already set.
2. Maps `var_os%%_*` to a filename pattern (`debian|ubuntu` → `-standard_`, `alpine|fedora|rocky|centos` → `-default_`).
3. Searches local `pveam list "$storage"` (`var_template_storage` / `TEMPLATE_STORAGE`, default `images`) for `vztmpl/<var_os>-<var_version><pattern>*_<arch>.tar.{zst,xz,gz}`, picking the highest version (`sort -t - -k 2 -V`).
4. Falls back to `_pveam_update` and Core's `_list_templates`.

### Export Filename (`tpl_template_name`, `lib/tpl_help.lib:245-281`)
- Calls `tpl_resolve_template` to get the source `TEMPLATE`.
- If `var_build` is empty: preserves the original catalog filename.
- If `var_build` is set: maps `var_os` to `${var_os}_${release}` when `OS_CODENAME["${var_os}:${var_version}"]` exists, strips `${var_os}-${var_version}-` from the source filename, and outputs `${os}-${var_build}-${suffix}`.

### Sysprep (`sysprep_lxc`, `lib/tpl_help.lib:1-89`)
Executed inside the container before export or `pct template`:
- Clears root shell history, SSH host keys (on Alpine/RHEL/when `sshd-keygen.service` exists), `/etc/machine-id`, D-Bus/systemd random seeds, `cloud-init` state, and DHCP leases.
- Purges package archives (`apt-get`, `apk`, `dnf`, `pacman`, `zypper`) while preserving repo metadata indexes for ZFS CoW.
- Cleans language caches (`pip`, `uv`, `npm`, `yarn`, `pnpm`, `go`, `cargo`, `gem`, `composer`), rotates/vacuums `journalctl`, truncates `/var/log/*`, and clears `/tmp` and `/var/tmp`.

### Archive Export (`tpl_template_export`, `lib/tpl_help.lib:144-243`)
1. Validates CTID, target filename, and storage path (`${storage}:vztmpl/${filename}`).
2. Stops the container if running.
3. Runs `vzdump "$ctid" --mode stop --compress zstd --dumpdir "$template_dir"` and validates the resulting `.tar.zst` with `zstd -t`.
4. If the target filename ends in `.tar.xz`, recompresses via `zstd -q -d -c | xz -T0 -c` and validates with `xz -t`.
5. Atomically moves the archive to `$template_path` and removes temporary files/logs.

---

## 5. Summary Matrix

| Mode | CTID Range | Existing CT Handling | `_pct_create` Path | Post-Build (`cs_script_footer`) |
| :--- | :--- | :--- | :--- | :--- |
| **`normal`** | `700+` (or fixed `var_ctid`) | None if `var_ctid` unset; removes `id == var_ctid` or `hostname == NSAPP` if set | `_pct_clone` (if `template: 1` matched) or `cs_original_pct_create` | `description` only |
| **`update`** | Reuses `800–899` (or falls back to `template`) | Starts existing `image` CT, runs `_pct_update_cmd` | Skipped (when existing found) | `sysprep_lxc` + `tpl_template_export` |
| **`template`** | `800+` | Removes all `800–899` `image` CTs matching `$NSAPP` | `cs_original_pct_create` | `sysprep_lxc` + `tpl_template_export` |
| **`clone`** | `900+` | Keeps ZFS-dependent `template: 1`s & newest on non-target storage; removes obsolete | `cs_original_pct_create` | `sysprep_lxc` + `pct stop` + `pct template` |
