---
name: bump-packages
description: Update everything pinned in the station NixOS flake to its latest sane version, including the flake inputs in flake.lock (nixpkgs, nixpkgs-unstable, home-manager, maccel and others) and the hand-pinned packages in station/pkgs/ that use a version or rev plus a hash (like Helium and dms-docker-manager). Use this whenever the user asks to bump, update or upgrade packages, versions, the flake, flake.lock, Helium or any pinned package in ~/station, even for a single package, or says something like "uppdatera allt" or "is anything outdated?".
---

# Bump packages in ~/station

The goal is for everything to be on the newest version that makes sense, with the system still building.
"Makes sense" is the important part: take updates within what is already chosen, and ask before changing a choice.

Don't use the `station-update` command.
It also runs `nixos-rebuild switch`, and the user switches themselves.

## 1. Flake inputs

Run `nix flake update` in `~/station`.
It moves each input to the newest commit on the branch or ref it follows already, which is always fine.

Then check whether a newer branch exists, but don't switch to it:

- `nixpkgs` follows a release branch like `nixos-26.05`.
  If a newer stable release is out (`git ls-remote https://github.com/NixOS/nixpkgs 'refs/heads/nixos-*'`), mention it.
  Moving to it is a release upgrade with breaking changes.
  `home-manager` must move with it to the matching `release-XX.YY`, and the comments that name the release need updating too.
  Only do this if the user says so.
- Inputs that follow a default branch (like `maccel`) have no such choice, so `nix flake update` covers them.

## 2. Hand-pinned packages

Find them all, don't assume the list is the same as last time:

```sh
grep -rnE 'fetchurl|fetchzip|fetchFromGitHub|fetchgit|hash = |sha256 = ' --include='*.nix' ~/station
```

Read each file's header comment first.
It often says why the package is pinned the way it is, and that decides what to update to.

For each one, find the newest version:

- **Releases** (`version` used in a release URL, like Helium): take the newest non-prerelease, from `gh release list -R <owner>/<repo> --exclude-pre-releases -L 5` or `gh api repos/<owner>/<repo>/releases/latest`.
  Make sure the release has the asset the URL expects (`gh release view <tag> -R <owner>/<repo> --json assets`).
  If it doesn't (assets still uploading, a renamed file), keep the old version and say why.
- **Commits** (`rev` set to a commit, like dms-docker-manager): take the newest commit on the branch that is used, from `git ls-remote https://github.com/<owner>/<repo> HEAD`.
  Set `version` to `<last tag>-unstable-<commit date>`, matching the existing style.
- **Notes that point elsewhere**: if a comment says to switch once something happens (for example a fork that should go back to upstream once a PR is merged), check whether it has happened (`gh pr view`).
  If it has, tell the user and suggest the switch, but don't make it unasked.

Then update the hash.
For a file URL, prefetch it and use the SRI hash it prints:

```sh
nix store prefetch-file --json --hash-type sha256 <url> | jq -r .hash
```

For `fetchFromGitHub`, put `hash = lib.fakeHash;` (or an empty string), build, and copy the real hash from the "got:" line in the error.
Don't guess or reuse hashes: a wrong hash for a cached path can silently keep the old source.

## 3. Packages taken from unstable

`flake.nix` has a list of packages taken from `nixpkgs-unstable`, each with a reason in the comment above.
These get updated by `nix flake update`, so there is nothing to bump.
If one is now new enough in stable and the reason no longer holds, you can mention it, but leave the list as it is.

## 4. Check that it builds

```sh
nix build ~/station#nixosConfigurations.station.config.system.build.toplevel --no-link
```

If something fails, find which update caused it.
Fix it if the fix is small and clear.
Otherwise roll back just that one (for an input, `git checkout flake.lock` and update the others by name with `nix flake update <input> ...`), and report it.

To see what actually changed in the system, you can compare with the current one:

```sh
nix build ~/station#nixosConfigurations.station.config.system.build.toplevel -o /tmp/new-system
nix store diff-closures /run/current-system /tmp/new-system
```

## 5. Report

Keep it short.
List every flake input and every hand-pinned package as a checklist, one line each, so nothing is silently left out:

```
✅ nixpkgs (stable): 2026-12-11 → 2026-12-15
✅ nixpkgs-unstable: 2026-12-09 → 2026-12-15
✅ home-manager: already newest
✅ Helium: 0.23.1.1 → 0.24.0.1
⚠️ dms-docker-manager: not updated, <why>
```

Use ✅ for updated or already newest, and ⚠️ for anything skipped, failed or waiting on the user (a new NixOS release, a fork that can go back to upstream).
Say whether the build passed.

Don't commit or switch unless asked.
If asked to commit, a message like `Update flake inputs and Helium` is enough, with no AI attribution.
