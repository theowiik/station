#!/usr/bin/env bash
# Usage: tests/linux-vm.sh fedora|ubuntu|arch
#
# Boot a throwaway VM of that distro (the latest release, with GNOME) and set up
# lazyterm in it the way the README says: Nix, then
# homeConfigurations.linux, then zsh as the login shell. Everything but the
# downloaded image is deleted when the VM shuts down.
# The VM logs in by itself as the main user, with password "vm".
#
# The repo is copied as it is now, uncommitted changes to tracked files included.
set -euo pipefail

distro=${1:-}
case "$distro" in
  fedora | ubuntu | arch) ;;
  *)
    echo "Usage: $0 fedora|ubuntu|arch" >&2
    exit 1
    ;;
esac

repo=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)

# QEMU and friends from this flake's nixpkgs.
if [ -z "${STATION_LINUX_VM:-}" ]; then
  exec env STATION_LINUX_VM=1 nix shell --inputs-from "$repo" \
    nixpkgs#qemu nixpkgs#xorriso nixpkgs#openssh nixpkgs#curl \
    -c "$0" "$@"
fi

user=$(nix eval --raw "$repo#homeConfigurations.linux.config.home.username")

# Sets url (the image) and sha256 (its checksum).
case "$distro" in
  fedora)
    releases=https://dl.fedoraproject.org/pub/fedora/linux/releases
    version=$(curl -fsSL "$releases/" | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -n | tail -1)
    images="$releases/$version/Cloud/x86_64/images"
    listing=$(curl -fsSL "$images/")
    image=$(grep -oE 'Fedora-Cloud-Base-Generic-[^"]+\.qcow2' <<<"$listing" | head -1)
    checksum=$(grep -oE 'Fedora-Cloud-[^"]+-CHECKSUM' <<<"$listing" | head -1)
    url="$images/$image"
    sha256=$(curl -fsSL "$images/$checksum" | grep -F "($image)" | awk '{print $NF}')
    ;;
  ubuntu)
    releases=https://cloud-images.ubuntu.com/releases
    version=$(curl -fsSL "$releases/" | grep -oE 'href="[0-9]+\.[0-9]+/"' | grep -oE '[0-9.]+[0-9]' | sort -V | tail -1)
    image="ubuntu-$version-server-cloudimg-amd64.img"
    url="$releases/$version/release/$image"
    sha256=$(curl -fsSL "$releases/$version/release/SHA256SUMS" | grep -F "*$image" | awk '{print $1}')
    ;;
  arch)
    images=https://geo.mirror.pkgbuild.com/images/latest
    image=$(curl -fsSL "$images/" | grep -oE 'Arch-Linux-x86_64-cloudimg-[0-9.]+\.qcow2' | head -1)
    version=${image#Arch-Linux-x86_64-cloudimg-}
    version=${version%.qcow2}
    url="$images/$image"
    sha256=$(curl -fsSL "$url.SHA256" | awk '{print $1}')
    ;;
esac

# The image is kept between runs.
cache="${XDG_CACHE_HOME:-$HOME/.cache}/station-linux-vm"
mkdir -p "$cache"
if [ ! -f "$cache/$image" ]; then
  echo "Downloading $image..." >&2
  curl -fL --progress-bar -o "$cache/$image.part" "$url"
  got=$(sha256sum "$cache/$image.part" | awk '{print $1}')
  if [ -z "$sha256" ] || [ "$sha256" != "$got" ]; then
    echo "Checksum mismatch for $image." >&2
    rm -f "$cache/$image.part"
    exit 1
  fi
  mv "$cache/$image.part" "$cache/$image"
fi

dir=$(mktemp -d -t "station-$distro-vm.XXXXXX")
qemu_pid=
cleanup() {
  [ -n "$qemu_pid" ] && kill "$qemu_pid" 2>/dev/null || true
  chmod -R u+w "$dir" 2>/dev/null
  rm -rf "$dir"
}
trap cleanup EXIT

# The repo with uncommitted changes, like the flake sees it.
git clone --quiet "$repo" "$dir/station"
if rev=$(git -C "$repo" stash create) && [ -n "$rev" ]; then
  git -C "$dir/station" fetch --quiet "$repo" "$rev"
  git -C "$dir/station" checkout --quiet --detach FETCH_HEAD
  echo "Note: uncommitted changes are included." >&2
fi
git -C "$dir/station" remote set-url origin https://github.com/theowiik/station.git

# The disk only stores changes on top of the image.
qemu-img create -q -f qcow2 -b "$cache/$image" -F qcow2 "$dir/disk.qcow2" 40G

# cloud-init: the user, with a throwaway SSH key and passwordless sudo.
ssh-keygen -q -t ed25519 -N "" -f "$dir/key"
mkdir "$dir/seed"
cat >"$dir/seed/meta-data" <<EOF
instance-id: station-$distro-vm
local-hostname: $distro-vm
EOF
cat >"$dir/seed/user-data" <<EOF
#cloud-config
users:
  - name: $user
    sudo: ALL=(ALL) NOPASSWD:ALL
    lock_passwd: false
    plain_text_passwd: vm
    ssh_authorized_keys:
      - $(cat "$dir/key.pub")
EOF
xorriso -as mkisofs -quiet -o "$dir/seed.iso" -V cidata -J -r "$dir/seed"

port=$((20000 + RANDOM % 20000))
qemu-system-x86_64 \
  -enable-kvm -cpu host -m 8192 -smp 4 \
  -drive file="$dir/disk.qcow2",if=virtio \
  -drive file="$dir/seed.iso",if=virtio,media=cdrom \
  -nic user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$port-:22 \
  -device virtio-vga-gl -display gtk,gl=on &
qemu_pid=$!

ssh_vm() {
  ssh -q -i "$dir/key" -p "$port" \
    -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 \
    "$user@127.0.0.1" "$@"
}

echo "Waiting for $distro $version to boot..." >&2
until ssh_vm true 2>/dev/null; do
  kill -0 "$qemu_pid" 2>/dev/null || exit 1
  sleep 3
done
# Exit code 2 means done with warnings, which is fine.
if ! ssh_vm cloud-init status --wait --long >"$dir/cloud-init.txt"; then
  grep -qE "^status: (done|degraded)" "$dir/cloud-init.txt" || { cat "$dir/cloud-init.txt" >&2; exit 1; }
  grep -A20 -iE "^(errors|recoverable_errors):" "$dir/cloud-init.txt" >&2 || true
fi

echo "Copying the repo..." >&2
tar -C "$dir" -c station | ssh_vm tar -x -C "~"

echo "Setting up the VM (GNOME, Nix, Home Manager). This takes a while..." >&2
ssh_vm "distro=$distro bash -s" <<'EOF'
set -euo pipefail

# GNOME with automatic login, and the distro's own zsh.
case "$distro" in
  fedora)
    sudo dnf install -y -q @workstation-product-environment zsh
    gdm=/etc/gdm/custom.conf
    ;;
  ubuntu)
    sudo apt-get update -q
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q ubuntu-desktop-minimal zsh
    gdm=/etc/gdm3/custom.conf
    ;;
  arch)
    sudo pacman -Syu --noconfirm --needed gnome gdm zsh
    sudo systemctl enable gdm
    gdm=/etc/gdm/custom.conf
    ;;
esac
sudo systemctl set-default graphical.target
sudo tee "$gdm" >/dev/null <<GDM
[daemon]
AutomaticLoginEnable=True
AutomaticLogin=$USER
GDM

curl -fsSL https://install.determinate.systems/nix | sh -s -- install --no-confirm
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh

# What `home-manager switch --flake ~/station#linux` does, without needing it yet.
generation=$(nix build --no-link --print-out-paths ~/station#homeConfigurations.linux.activationPackage)
HOME_MANAGER_BACKUP_EXT=hm-backup "$generation/activate"

# GPU drivers for kitty, as the switch asks.
setup=$(ls /nix/store/*-non-nixos-gpu/bin/non-nixos-gpu-setup 2>/dev/null | head -1)
sudo "$setup"

# The distro's own zsh, which reads the same ~/.zshrc. On Fedora, SELinux keeps
# sshd and GDM from following ~/.nix-profile, so a shell from there locks you out.
sudo usermod -s /usr/bin/zsh "$USER"
EOF

echo "Done. Rebooting into GNOME; open kitty from the app grid. Shut the VM down to delete it." >&2
ssh_vm sudo systemctl reboot || true
wait "$qemu_pid" || true
