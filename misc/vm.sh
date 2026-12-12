#!/usr/bin/env bash
# Boot a throwaway VM of the station config, built from a fresh clone of the
# committed repo, then delete everything when it shuts down.
# Log in as the main user with password "vm".
set -euo pipefail

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
if [ -n "$(git -C "$repo" status --porcelain)" ]; then
  echo "Note: uncommitted changes are not in the VM." >&2
fi

dir=$(mktemp -d -t station-vm.XXXXXX)
trap 'rm -rf "$dir"' EXIT

git clone --quiet "$repo" "$dir/station"
nix build "$dir/station#nixosConfigurations.station.config.system.build.vm" \
  --out-link "$dir/result"
NIX_DISK_IMAGE="$dir/disk.qcow2" "$dir/result/bin/run-station-vm"
