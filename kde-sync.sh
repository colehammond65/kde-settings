#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/colehammond65/kde-settings.git"
REPO_DIR="$HOME/kde-settings"

CONFIG_DIR="$REPO_DIR/config"
LOCAL_SHARE_DIR="$REPO_DIR/local-share"
BASH_DIR="$REPO_DIR/bash"

REQUIRED_CMDS=(git rsync)

KDE_CONFIG_FILES=(
  plasma-org.kde.plasma.desktop-appletsrc
  plasmashellrc
  kdeglobals
  kwinrc
  kscreenlockerrc
  kcminputrc
  konsolerc
  gtkrc
)

KDE_SHARE_DIRS=(
  plasma
  color-schemes
  aurorae
  icons
  themes
  wallpapers
  konsole
)

# ------------------------------
check_dependencies() {
  local missing=()
  for cmd in "${REQUIRED_CMDS[@]}"; do
    command -v "$cmd" >/dev/null || missing+=("$cmd")
  done
  (( ${#missing[@]} == 0 )) || {
    echo "Missing dependencies: ${missing[*]}"
    exit 1
  }
}

# ------------------------------
enable_fastfetch() {
  command -v fastfetch >/dev/null || return
  grep -q fastfetch ~/.bashrc 2>/dev/null || {
    echo -e "\n# Fastfetch\ncommand -v fastfetch >/dev/null && fastfetch" >> ~/.bashrc
  }
}

# ------------------------------
export_settings() {
  echo "Exporting minimal KDE + shell config..."

  mkdir -p "$CONFIG_DIR" "$LOCAL_SHARE_DIR" "$BASH_DIR"

  echo "→ KDE config files"
  for file in "${KDE_CONFIG_FILES[@]}"; do
    [[ -f ~/.config/$file ]] && cp ~/.config/$file "$CONFIG_DIR/"
  done

  echo "→ Fastfetch config"
  [[ -d ~/.config/fastfetch ]] && rsync -a ~/.config/fastfetch "$CONFIG_DIR/"

  echo "→ KDE shared assets"
  for dir in "${KDE_SHARE_DIRS[@]}"; do
    [[ -d ~/.local/share/$dir ]] && rsync -a ~/.local/share/$dir "$LOCAL_SHARE_DIR/"
  done

  echo "→ Bash config"
  rsync -a ~/.bashrc ~/.bash_profile ~/.bash_aliases "$BASH_DIR/" 2>/dev/null || true

  cd "$REPO_DIR"
  git pull origin main --rebase || true
  git add .
  git commit -m "Update KDE appearance and shell config" || true
  git push origin main
}

# ------------------------------
import_settings() {
  echo "Importing KDE appearance and shell config..."

  [[ -d "$REPO_DIR/.git" ]] || git clone "$REPO_URL" "$REPO_DIR"
  cd "$REPO_DIR" && git pull origin main

  echo "→ Restoring KDE config files"
  mkdir -p ~/.config
  rsync -a "$CONFIG_DIR/" ~/.config/

  echo "→ Restoring KDE shared assets"
  mkdir -p ~/.local/share
  rsync -a "$LOCAL_SHARE_DIR/" ~/.local/share/

  echo "→ Restoring bash config"
  rsync -a "$BASH_DIR/" ~/

  enable_fastfetch

  kbuildsycoca6 --noincremental 2>/dev/null || true

  echo "Done. Log out and back in to apply KDE changes."
}

# ------------------------------
check_dependencies

case "${1:-}" in
  -e|--export) export_settings ;;
  -i|--import) import_settings ;;
  *) echo "Usage: $0 -e | -i" ;;
esac
