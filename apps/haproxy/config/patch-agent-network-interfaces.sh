
#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

python3 - "$SCRIPT_DIR" <<'PY'
from pathlib import Path
import shutil
import subprocess
import sys

directory = Path(sys.argv[1])
targets = sorted(directory.glob("install-agent-*.sh"))

if not targets:
    raise SystemExit(f"ERROR: No install-agent-*.sh files found in {directory}")

old_collector = r'''    local network_interfaces=$(ip link show | grep '^[0-9]' | awk -F': ' '{print $2}' | tr '\n' ',' | sed 's/,$//' 2>/dev/null || echo "")'''

new_collector = r'''    local network_interfaces_json='['
    local iface_path iface
    for iface_path in /sys/class/net/*; do
        [[ -L "$iface_path" ]] || continue
        iface="${iface_path##*/}"
        [[ "$iface" == "lo" ]] && continue
        [[ "$network_interfaces_json" != "[" ]] && network_interfaces_json+=","
        network_interfaces_json+="\"$iface\""
    done
    network_interfaces_json+="]"'''

old_json = r'''    "network_interfaces": ["${network_interfaces//,/\",\"}"],'''
new_json = r'''    "network_interfaces": $network_interfaces_json,'''

old_daemon = r'''        net_ifaces=$(ls /sys/class/net 2>/dev/null | grep -vE '^lo$' | tr '\n' ',' | sed 's/,$//')'''

new_daemon = r'''        net_ifaces=$(for iface_path in /sys/class/net/*; do
            [[ -L "$iface_path" ]] || continue
            iface="${iface_path##*/}"
            [[ "$iface" == "lo" ]] && continue
            printf '%s\n' "$iface"
        done | paste -sd, -)'''

plans = []
skipped = []
recognized = 0

# Preflight every installer before modifying any file.
for path in targets:
    source = path.read_text()

    counts = {
        "old_collector": source.count(old_collector),
        "new_collector": source.count(new_collector),
        "old_json": source.count(old_json),
        "new_json": source.count(new_json),
        "old_daemon": source.count(old_daemon),
        "new_daemon": source.count(new_daemon),
    }

    collector_total = counts["old_collector"] + counts["new_collector"]
    json_total = counts["old_json"] + counts["new_json"]
    daemon_total = counts["old_daemon"] + counts["new_daemon"]

    if collector_total == json_total == daemon_total == 0:
        skipped.append(path.name)
        continue

    recognized += 1

    if collector_total == 0 or collector_total != json_total:
        raise SystemExit(
            f"ERROR: {path.name}: collector/JSON mismatch: {counts}"
        )

    if daemon_total > 1:
        raise SystemExit(
            f"ERROR: {path.name}: unexpected daemon collector count: {counts}"
        )

    updated = source
    updated = updated.replace(old_collector, new_collector)
    updated = updated.replace(old_json, new_json)
    updated = updated.replace(old_daemon, new_daemon)

    if updated != source:
        backup = Path(str(path) + ".bak")
        if backup.exists():
            raise SystemExit(
                f"ERROR: {path.name} needs patching, but backup exists: {backup}"
            )

        # Validate the resulting Bash before writing anything.
        result = subprocess.run(
            ["bash", "-n"],
            input=updated,
            text=True,
            capture_output=True,
        )

        if result.returncode != 0:
            raise SystemExit(
                f"ERROR: Generated patch fails bash -n for {path.name}:\n"
                f"{result.stderr}"
            )

        plans.append((path, source, updated, backup))
    else:
        print(f"ALREADY PATCHED: {path.name}")

if recognized == 0:
    raise SystemExit("ERROR: No matching agent collector implementations found.")

# All files passed preflight. Now back up and apply changes.
for path, source, updated, backup in plans:
    shutil.copy2(path, backup)
    path.write_text(updated)
    print(f"PATCHED: {path.name}")
    print(f"BACKUP:  {backup.name}")

for name in skipped:
    print(f"SKIPPED (no matching collector): {name}")

print(
    f"\nComplete: {len(plans)} patched, "
    f"{recognized - len(plans)} already correct, "
    f"{len(skipped)} skipped."
)
PY
