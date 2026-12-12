#!/usr/bin/env bash
# Boot a throwaway VM of the station config, built from a fresh clone of the
# committed repo, then delete everything when it shuts down.
# Log in as the main user with password "vm".
#
# --clean first builds into an empty Nix store, like a new machine: everything
# is downloaded from the binary caches or built from source, so a dead source
# URL fails here. Slow and uses tens of GB, all deleted afterwards.
set -euo pipefail

clean=false
if [ "${1:-}" = "--clean" ]; then
  clean=true
fi

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
if [ -n "$(git -C "$repo" status --porcelain)" ]; then
  echo "Note: uncommitted changes are not in the VM." >&2
fi

dir=$(mktemp -d -t station-vm.XXXXXX)
# Store files are read-only, so make them writable before deleting.
trap 'chmod -R u+w "$dir" 2>/dev/null; rm -rf "$dir"' EXIT

git clone --quiet "$repo" "$dir/station"
vm="$dir/station#nixosConfigurations.station.config.system.build.vm"

if $clean; then
  echo "Building into an empty store in $dir/store..." >&2
  nix build "$vm" --store "$dir/store" --no-link
  echo "Clean build OK: every source could be fetched." >&2
fi

nix build "$vm" --out-link "$dir/result"
NIX_DISK_IMAGE="$dir/disk.qcow2" "$dir/result/bin/run-station-vm"
