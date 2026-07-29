#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DEFAULT_REPO_DIR="$HOME/kde-settings"
if [[ -d "$SCRIPT_DIR/.git" ]]; then
  DEFAULT_REPO_DIR="$SCRIPT_DIR"
fi

REPO_URL="${KDE_SYNC_REPO_URL:-https://github.com/colehammond65/kde-settings.git}"
REPO_DIR="${KDE_SYNC_REPO_DIR:-$DEFAULT_REPO_DIR}"
BRANCH="${KDE_SYNC_BRANCH:-main}"

MODE=""
DRY_RUN=0
CREATE_BACKUP=0
ASSUME_YES=0
INCLUDE_ASSETS=0
GIT_COMMIT=0
GIT_PUSH=0
NO_SANITIZE=0
COMMIT_MESSAGE="Update KDE sync snapshot"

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

CORE_SHARE_DIRS=(
  konsole
)

ASSET_SHARE_DIRS=(
  plasma
  color-schemes
  aurorae
  icons
  themes
  wallpapers
)

log() {
  printf '[kde-sync] %s\n' "$*"
}

warn() {
  printf '[kde-sync][warn] %s\n' "$*" >&2
}

die() {
  printf '[kde-sync][error] %s\n' "$*" >&2
  exit 1
}

run_cmd() {
  if (( DRY_RUN )); then
    log "[dry-run] $*"
    return 0
  fi
  "$@"
}

usage() {
  cat <<'EOF'
Usage:
  kde-sync.sh --export [options]
  kde-sync.sh --import [options]

Modes:
  -e, --export              Export local settings into repo snapshot
  -i, --import              Import snapshot into local machine

Options:
      --with-assets         Include heavy asset pack (icons, themes, wallpapers, plasma)
      --core-only           Core profile only (default)
      --dry-run             Print actions without changing files
      --backup              Backup target files before import
      --yes                 Skip import confirmation prompt
      --no-sanitize         Skip portability sanitization during export
      --repo-dir <path>     Override repository directory
      --repo-url <url>      Override repository clone URL
      --branch <name>       Override git branch (default: main)
      --git-commit          Create git commit after export
      --git-push            Push to remote after export (implies --git-commit)
      --commit-message <m>  Commit message to use with --git-commit
  -h, --help                Show this help text

Examples:
  kde-sync.sh --export --core-only
  kde-sync.sh --export --with-assets --git-commit --git-push
  kde-sync.sh --import --backup --yes
  kde-sync.sh --import --with-assets --backup
EOF
}

parse_args() {
  while (( $# > 0 )); do
    case "$1" in
      -e|--export)
        MODE="export"
        ;;
      -i|--import)
        MODE="import"
        ;;
      --with-assets)
        INCLUDE_ASSETS=1
        ;;
      --core-only)
        INCLUDE_ASSETS=0
        ;;
      --dry-run)
        DRY_RUN=1
        ;;
      --backup)
        CREATE_BACKUP=1
        ;;
      --yes)
        ASSUME_YES=1
        ;;
      --git-commit)
        GIT_COMMIT=1
        ;;
      --git-push)
        GIT_PUSH=1
        GIT_COMMIT=1
        ;;
      --no-sanitize)
        NO_SANITIZE=1
        ;;
      --repo-dir)
        shift
        (( $# > 0 )) || die "--repo-dir requires a path"
        REPO_DIR="$1"
        ;;
      --repo-url)
        shift
        (( $# > 0 )) || die "--repo-url requires a URL"
        REPO_URL="$1"
        ;;
      --branch)
        shift
        (( $# > 0 )) || die "--branch requires a branch name"
        BRANCH="$1"
        ;;
      --commit-message)
        shift
        (( $# > 0 )) || die "--commit-message requires text"
        COMMIT_MESSAGE="$1"
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        die "Unknown option: $1"
        ;;
    esac
    shift
  done

  [[ -n "$MODE" ]] || {
    usage
    exit 1
  }
}

init_paths() {
  CORE_ROOT="$REPO_DIR/core-config"
  CORE_CONFIG_DIR="$CORE_ROOT/config"
  CORE_BASH_DIR="$CORE_ROOT/bash"
  CORE_LOCAL_SHARE_DIR="$CORE_ROOT/local-share"

  ASSET_ROOT="$REPO_DIR/asset-pack"
  ASSET_LOCAL_SHARE_DIR="$ASSET_ROOT/local-share"

  LEGACY_CONFIG_DIR="$REPO_DIR/config"
  LEGACY_BASH_DIR="$REPO_DIR/bash"
  LEGACY_LOCAL_SHARE_DIR="$REPO_DIR/local-share"
}

check_dependencies() {
  local missing=()
  local cmd
  for cmd in "${REQUIRED_CMDS[@]}"; do
    command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
  done

  (( ${#missing[@]} == 0 )) || die "Missing dependencies: ${missing[*]}"
}

ensure_repo_directory() {
  if [[ -d "$REPO_DIR/.git" ]]; then
    return 0
  fi

  if [[ -d "$REPO_DIR" ]] && [[ -n "$(ls -A "$REPO_DIR" 2>/dev/null || true)" ]]; then
    die "Repository directory exists but is not a git repo: $REPO_DIR"
  fi

  log "Cloning repository into $REPO_DIR"
  run_cmd git clone "$REPO_URL" "$REPO_DIR"
}

update_repo() {
  [[ -d "$REPO_DIR/.git" ]] || die "Not a git repository: $REPO_DIR"
  run_cmd git -C "$REPO_DIR" fetch origin "$BRANCH"

  if git -C "$REPO_DIR" show-ref --verify --quiet "refs/heads/$BRANCH"; then
    run_cmd git -C "$REPO_DIR" checkout "$BRANCH"
  else
    run_cmd git -C "$REPO_DIR" checkout -b "$BRANCH" "origin/$BRANCH"
  fi

  run_cmd git -C "$REPO_DIR" pull --rebase --autostash origin "$BRANCH"
}

enable_fastfetch() {
  command -v fastfetch >/dev/null 2>&1 || return 0
  grep -q "command -v fastfetch" "$HOME/.bashrc" 2>/dev/null || {
    if (( DRY_RUN )); then
      log "[dry-run] append fastfetch launcher to $HOME/.bashrc"
    else
      printf '\n# Fastfetch\ncommand -v fastfetch >/dev/null && fastfetch\n' >> "$HOME/.bashrc"
    fi
  }
}

sanitize_exported_configs() {
  (( NO_SANITIZE )) && {
    log "Sanitization skipped (--no-sanitize)"
    return 0
  }

  local appletsrc="$CORE_CONFIG_DIR/plasma-org.kde.plasma.desktop-appletsrc"
  [[ -f "$appletsrc" ]] || return 0

  log "Sanitizing machine-specific and personal values"
  if (( DRY_RUN )); then
    log "[dry-run] sanitize $appletsrc"
    return 0
  fi

  sed -E -i \
    -e 's|^Image=file:///home/[^/]+/.*$|Image=|g' \
    -e 's|^SlidePaths=/home/[^,]+/.local/share/wallpapers/,/usr/share/wallpapers/|SlidePaths=/usr/share/wallpapers/|g' \
    -e 's|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}|redacted@example.com|g' \
    "$appletsrc"
}

sync_git_if_requested() {
  if (( ! GIT_COMMIT && ! GIT_PUSH )); then
    log "Skipping git commit/push (use --git-commit and/or --git-push)"
    return 0
  fi

  run_cmd git -C "$REPO_DIR" add "$CORE_ROOT" "$ASSET_ROOT"

  if (( DRY_RUN )); then
    log "[dry-run] would create commit and optional push"
    return 0
  fi

  if git -C "$REPO_DIR" diff --cached --quiet; then
    update_repo
    (( GIT_PUSH )) && run_cmd git -C "$REPO_DIR" push origin "$BRANCH"
    log "No staged changes to commit"
    return 0
  fi

  run_cmd git -C "$REPO_DIR" commit -m "$COMMIT_MESSAGE"
  update_repo
  (( GIT_PUSH )) && run_cmd git -C "$REPO_DIR" push origin "$BRANCH"
}

copy_if_exists() {
  local source=$1
  local destination=$2

  [[ -e "$source" ]] || return 0
  run_cmd rsync -a "$source" "$destination/"
}

backup_targets() {
  local timestamp
  timestamp=$(date +%Y%m%d-%H%M%S)
  local backup_root="$HOME/.local/state/kde-sync/backups/$timestamp"

  log "Creating import backup at $backup_root"
  if (( DRY_RUN )); then
    log "[dry-run] backup selected config, shell, and local-share targets"
    return 0
  fi

  mkdir -p "$backup_root/config" "$backup_root/home" "$backup_root/local-share"

  local file
  for file in "${KDE_CONFIG_FILES[@]}"; do
    [[ -f "$HOME/.config/$file" ]] && cp -a "$HOME/.config/$file" "$backup_root/config/"
  done

  [[ -d "$HOME/.config/fastfetch" ]] && rsync -a "$HOME/.config/fastfetch" "$backup_root/config/"

  local dotfile
  for dotfile in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_aliases"; do
    [[ -f "$dotfile" ]] && cp -a "$dotfile" "$backup_root/home/"
  done

  local dir
  for dir in "${CORE_SHARE_DIRS[@]}"; do
    [[ -d "$HOME/.local/share/$dir" ]] && rsync -a "$HOME/.local/share/$dir" "$backup_root/local-share/"
  done

  if (( INCLUDE_ASSETS )); then
    for dir in "${ASSET_SHARE_DIRS[@]}"; do
      [[ -d "$HOME/.local/share/$dir" ]] && rsync -a "$HOME/.local/share/$dir" "$backup_root/local-share/"
    done
  fi

  log "Backup completed"
}

confirm_import() {
  (( ASSUME_YES )) && return 0
  (( DRY_RUN )) && return 0

  printf 'Import will overwrite files in ~/.config, ~/.local/share, and ~. Continue? [y/N]: '
  local answer
  read -r answer
  [[ "$answer" =~ ^[Yy]$ ]] || die "Import aborted"
}

export_settings() {
  log "Exporting KDE snapshot (core profile)"
  ensure_repo_directory

  run_cmd mkdir -p "$CORE_CONFIG_DIR" "$CORE_BASH_DIR" "$CORE_LOCAL_SHARE_DIR"
  (( INCLUDE_ASSETS )) && run_cmd mkdir -p "$ASSET_LOCAL_SHARE_DIR"

  log "Collecting core config files"
  local file
  for file in "${KDE_CONFIG_FILES[@]}"; do
    [[ -f "$HOME/.config/$file" ]] && run_cmd cp "$HOME/.config/$file" "$CORE_CONFIG_DIR/"
  done

  [[ -d "$HOME/.config/fastfetch" ]] && run_cmd rsync -a "$HOME/.config/fastfetch" "$CORE_CONFIG_DIR/"

  log "Collecting core local-share assets"
  local dir
  for dir in "${CORE_SHARE_DIRS[@]}"; do
    copy_if_exists "$HOME/.local/share/$dir" "$CORE_LOCAL_SHARE_DIR"
  done

  if (( INCLUDE_ASSETS )); then
    log "Collecting optional asset pack"
    for dir in "${ASSET_SHARE_DIRS[@]}"; do
      copy_if_exists "$HOME/.local/share/$dir" "$ASSET_LOCAL_SHARE_DIR"
    done
  else
    log "Skipping optional asset pack (use --with-assets to include)"
  fi

  log "Collecting shell dotfiles"
  for file in "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.bash_aliases"; do
    [[ -f "$file" ]] && run_cmd rsync -a "$file" "$CORE_BASH_DIR/"
  done

  sanitize_exported_configs
  sync_git_if_requested

  log "Export complete"
}

resolve_source_paths() {
  if [[ -d "$CORE_CONFIG_DIR" ]]; then
    SRC_CONFIG_DIR="$CORE_CONFIG_DIR"
  else
    SRC_CONFIG_DIR="$LEGACY_CONFIG_DIR"
  fi

  if [[ -d "$CORE_BASH_DIR" ]]; then
    SRC_BASH_DIR="$CORE_BASH_DIR"
  else
    SRC_BASH_DIR="$LEGACY_BASH_DIR"
  fi

  if [[ -d "$CORE_LOCAL_SHARE_DIR" ]]; then
    SRC_CORE_SHARE_BASE="$CORE_LOCAL_SHARE_DIR"
  else
    SRC_CORE_SHARE_BASE="$LEGACY_LOCAL_SHARE_DIR"
  fi

  if [[ -d "$ASSET_LOCAL_SHARE_DIR" ]]; then
    SRC_ASSET_SHARE_BASE="$ASSET_LOCAL_SHARE_DIR"
  else
    SRC_ASSET_SHARE_BASE="$LEGACY_LOCAL_SHARE_DIR"
  fi
}

import_settings() {
  log "Importing KDE snapshot"
  ensure_repo_directory
  update_repo
  resolve_source_paths

  [[ -d "$SRC_CONFIG_DIR" ]] || die "Missing config source directory: $SRC_CONFIG_DIR"
  [[ -d "$SRC_BASH_DIR" ]] || die "Missing bash source directory: $SRC_BASH_DIR"
  [[ -d "$SRC_CORE_SHARE_BASE" ]] || warn "Core local-share source is missing: $SRC_CORE_SHARE_BASE"

  confirm_import
  (( CREATE_BACKUP )) && backup_targets

  run_cmd mkdir -p "$HOME/.config" "$HOME/.local/share"

  log "Restoring core config"
  run_cmd rsync -a "$SRC_CONFIG_DIR/" "$HOME/.config/"

  local dir
  if [[ -d "$SRC_CORE_SHARE_BASE" ]]; then
    log "Restoring core local-share files"
    for dir in "${CORE_SHARE_DIRS[@]}"; do
      [[ -d "$SRC_CORE_SHARE_BASE/$dir" ]] && run_cmd rsync -a "$SRC_CORE_SHARE_BASE/$dir" "$HOME/.local/share/"
    done
  fi

  if (( INCLUDE_ASSETS )) && [[ -d "$SRC_ASSET_SHARE_BASE" ]]; then
    log "Restoring optional asset pack"
    for dir in "${ASSET_SHARE_DIRS[@]}"; do
      [[ -d "$SRC_ASSET_SHARE_BASE/$dir" ]] && run_cmd rsync -a "$SRC_ASSET_SHARE_BASE/$dir" "$HOME/.local/share/"
    done
  else
    log "Skipping optional asset pack (use --with-assets to include)"
  fi

  log "Restoring shell dotfiles"
  run_cmd rsync -a "$SRC_BASH_DIR/" "$HOME/"

  enable_fastfetch

  if command -v kbuildsycoca6 >/dev/null 2>&1; then
    run_cmd kbuildsycoca6 --noincremental
  else
    warn "kbuildsycoca6 not found; skip KDE cache refresh"
  fi

  log "Import complete. Log out and back in for full KDE changes."
}

main() {
  parse_args "$@"
  init_paths
  check_dependencies

  case "$MODE" in
    export) export_settings ;;
    import) import_settings ;;
    *) die "Unknown mode: $MODE" ;;
  esac
}

main "$@"
