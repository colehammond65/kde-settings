# KDE Settings Sync

Portable KDE Plasma sync with a safer default workflow.

The repo is managed by `kde-sync.sh`, which exports and imports your desktop setup across Linux machines.

## What Changed

This project now uses a **split snapshot model**:

- **Core profile** (small, fast, portable): KDE config files, Konsole profiles, Bash dotfiles, fastfetch config.
- **Asset pack** (optional, heavy): icons, themes, wallpapers, aurorae, and plasma assets.

By default, sync operations use **core profile only**. Add `--with-assets` when you want the full visual pack.

## Features

- Safe import flow with confirmation prompt (`--yes` to skip prompt).
- Optional backup before import (`--backup`).
- Dry-run mode (`--dry-run`) for previewing actions.
- Explicit git actions (`--git-commit`, `--git-push`) instead of automatic pushes.
- Export sanitization of machine-specific wallpaper paths and obvious email strings.
- Backward-compatible import support for older repo layouts (`config/`, `bash/`, `local-share/`).

## Usage

### 1) Export

Core profile only (default):

```bash
chmod +x kde-sync.sh
./kde-sync.sh --export
```

Export with full asset pack:

```bash
./kde-sync.sh --export --with-assets
```

Export + commit + push explicitly:

```bash
./kde-sync.sh --export --with-assets --git-commit --git-push
```

Preview only:

```bash
./kde-sync.sh --export --with-assets --dry-run
```

### 2) Import

Core profile only:

```bash
./kde-sync.sh --import
```

Import full profile with backup:

```bash
./kde-sync.sh --import --with-assets --backup
```

Non-interactive import:

```bash
./kde-sync.sh --import --yes
```

### 3) Common options

```text
--with-assets         Include icons/themes/wallpapers/plasma assets
--core-only           Force core-only mode
--dry-run             Show actions without changing files
--backup              Backup target files before import
--yes                 Skip import confirmation
--no-sanitize         Skip export sanitization
--repo-dir <path>     Use a different local repo directory
--repo-url <url>      Use a different git remote URL
--branch <name>       Use a different git branch
--git-commit          Commit export snapshot changes
--git-push            Push export snapshot changes (implies commit)
--commit-message <m>  Custom commit message
```

## Repository Layout

```text
kde-settings/
├── kde-sync.sh
├── core-config/
│   ├── config/
│   ├── bash/
│   └── local-share/
├── asset-pack/
│   └── local-share/
├── config/            # legacy layout (import fallback)
├── bash/              # legacy layout (import fallback)
├── local-share/       # legacy layout (import fallback)
└── README.md
```

## Notes and Caveats

- KDE config can still contain host-specific details (display layout, hardware, plugins).
- Export sanitization removes only the most common portability issues; it is intentionally conservative.
- For best cross-machine results, use core sync first, then selectively enable asset pack.
- Some changes still require a full logout/login before they appear.

## Backups

When `--backup` is enabled during import, backups are saved under:

```text
~/.local/state/kde-sync/backups/<timestamp>/
```

## Troubleshooting

### Import looks incomplete

- Log out and back in.
- Re-apply your global theme.
- If importing core-only, rerun with `--with-assets`.

### Asset themes/icons missing

- Ensure relevant theme/icon packages are installed on target machine.
- Verify files exist in `asset-pack/local-share/` (or legacy `local-share/`).

### Git operations fail

- Check remote access and credentials.
- Confirm you ran export with `--git-commit` and/or `--git-push`.
- Confirm branch and repo options are correct.

### `kbuildsycoca6` missing

- The script continues without cache rebuild.
- Install KDE Frameworks tools package for your distro if needed.

## License

This repository contains personal configuration files and scripts. Reuse or adapt freely.
