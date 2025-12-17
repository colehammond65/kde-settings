# KDE Settings Sync

This repository contains a portable backup of my KDE Plasma desktop configuration, Konsole profiles, Bash setup, themes, icons, wallpapers, and fastfetch configuration. It allows you to easily **sync your desktop setup across multiple machines** or restore your configuration on a new system.

The setup is managed via a single script: `kde-sync.sh`, which handles both exporting and importing your settings to/from this Git repository.

---

## Features

- Backup & restore:
  - KDE Plasma settings (panels, widgets, layouts)
  - Konsole profiles
  - Bash configuration (`.bashrc`, `.bash_profile`, `.bash_aliases`)
  - Themes, icons, color schemes, Aurorae window decorations
  - Wallpapers
  - Fastfetch configuration
- Unified script (`kde-sync.sh`) handles both export and import
- Automatically pushes exported changes to Git
- Handles ownership and KDE cache rebuilds for immediate use
- Tracks itself in the repo for easy reuse

---

## Usage

### Export (push your current setup to the repo)

```bash
chmod +x kde-sync.sh
./kde-sync.sh -e
```

This will:
- Collect all KDE, Bash, Konsole, themes, and wallpaper files.
- Add them to the Git repository.
- Commit and push to https://github.com/colehammond65/kde-settings.git.

Import (restore setup on this machine)

```chmod +x kde-sync.sh
./kde-sync.sh -i
```

This will:
- Clone or update the repository.
- Copy all files to their proper locations.
- Fix permissions.
- Rebuild KDE caches so settings are applied immediately.

You may need to log out and back in and re-apply your Global Theme.

Import One-Liner (new machine)

If you are on a fresh system, you can restore everything in a single command:

```
bash -c "$(curl -fsSL https://raw.githubusercontent.com/colehammond65/kde-settings/main/kde-sync.sh)" -i
```

Or with wget:

```
bash -c "$(wget -qO- https://raw.githubusercontent.com/colehammond65/kde-settings/main/kde-sync.sh)" -i
```

This will automatically download the script, clone the repo, and restore your KDE/Bash setup in one step.

## Notes / Caveats:
- Different screen resolutions or monitor setups may require adjusting panel positions manually.
- KDE widgets and panels are stored in:
    ~/.config/plasmashellrc
    ~/.config/plasma-org.kde.plasma.desktop-appletsrc
- Wayland vs X11 differences may require minor adjustments.
- Only KDE, Bash, Konsole, themes, icons, wallpapers, and fastfetch are tracked — system-specific settings like touchpad, GPU-specific KWin rules, or screen layouts are not included.
- Ensure all necessary KDE theme packages are installed on the target machine for full visual fidelity.

## Structure
```
kde-settings/
├── kde-sync.sh       # Unified import/export script
├── config/           # KDE configs, panels, widgets, fastfetch
├── local-share/      # Themes, icons, wallpapers, Konsole profiles
├── bash/             # Bash configuration
└── README.md
```
## License

This repository is personal configuration files and scripts. Feel free to reuse, adapt, or modify for your own setup.
