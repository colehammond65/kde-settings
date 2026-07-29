#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

remote="$tmpdir/remote.git"
seed="$tmpdir/seed"
snapshot="$tmpdir/snapshot"
home="$tmpdir/home"

git init --bare --initial-branch=main "$remote" >/dev/null
git clone "$remote" "$seed" >/dev/null 2>&1
git -C "$seed" config user.name Test
git -C "$seed" config user.email test@example.com
mkdir -p "$seed/core-config/config"
printf '[General]\nColorScheme=Old\n' > "$seed/core-config/config/kdeglobals"
printf 'original\n' > "$seed/kde-sync.sh"
git -C "$seed" add core-config/config/kdeglobals kde-sync.sh
git -C "$seed" commit -m Initial >/dev/null
git -C "$seed" push origin main >/dev/null
git clone "$remote" "$snapshot" >/dev/null 2>&1
git -C "$snapshot" config user.name Test
git -C "$snapshot" config user.email test@example.com
printf '[General]\nColorScheme=New\n' > "$snapshot/core-config/config/kdeglobals"
printf 'local change\n' > "$snapshot/kde-sync.sh"

mkdir -p "$home/.config"
printf '[General]\nColorScheme=New\n' > "$home/.config/kdeglobals"

HOME="$home" KDE_SYNC_REPO_DIR="$snapshot" KDE_SYNC_REPO_URL="$remote" \
  "$repo_root/kde-sync.sh" --export --with-assets --git-commit --git-push >/dev/null

[[ "$(git -C "$snapshot" log -1 --format=%s)" == "Update KDE sync snapshot" ]]
grep -qx 'local change' "$snapshot/kde-sync.sh"

git -C "$snapshot" commit --allow-empty -m Pending >/dev/null
HOME="$home" KDE_SYNC_REPO_DIR="$snapshot" KDE_SYNC_REPO_URL="$remote" \
  "$repo_root/kde-sync.sh" --export --with-assets --git-commit --git-push >/dev/null

[[ "$(git --git-dir="$remote" log -1 --format=%s)" == "Pending" ]]
