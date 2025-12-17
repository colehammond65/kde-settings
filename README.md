# KDE Settings Sync

This repository contains a portable backup of my KDE Plasma desktop configuration, Konsole profiles, Bash setup, themes, icons, wallpapers, and fastfetch configuration. It allows you to easily **sync your desktop setup across multiple machines** or restore your configuration on a new system.

The setup is managed via a single script: `kde-sync.sh`, which handles both exporting and importing your settings to/from this Git repository.

---

## Features

- Backup & restore:
  - **KDE Plasma settings** (panels, widgets, layouts, desktop configuration)
  - **KDE shortcuts** (global shortcuts, custom hotkeys)
  - **KDE system settings** (session management, lockscreen, notifications, launcher)
  - **KDE applications** (Dolphin file manager, KRunner)
  - **Konsole profiles** and configuration
  - **Bash configuration** (`.bashrc`, `.bash_profile`, `.bash_aliases`)
  - **Themes** (KDE themes, icons, color schemes, Aurorae window decorations)
  - **Wallpapers**
  - **GTK theme integration** (GTK 3 and GTK 4 settings)
  - **Font configuration**
  - **Clipboard manager** (Klipper data)
  - **Fastfetch configuration**
- Unified script (`kde-sync.sh`) handles both export and import
- Dependency checking and validation
- Automatically pushes exported changes to Git
- Handles ownership and KDE cache rebuilds for immediate use
- Machine-agnostic warnings and guidance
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

### Machine-Specific Settings
The script handles most KDE Plasma settings in a machine-agnostic way, but some settings may require manual adjustment:

- **Screen Resolution & Layout**: Different screen resolutions or monitor setups may require adjusting panel positions and widget placements manually.
- **Input Devices**: Touchpad, mouse, and keyboard settings are hardware-specific.
- **KWin Effects**: GPU-specific compositor settings may need adjustment.
- **Wayland vs X11**: Minor differences between display servers may require adjustments.

### Important Configuration Files Backed Up

**KDE Plasma Core:**
- `plasmashellrc` - Panel layouts and widgets
- `plasma-org.kde.plasma.desktop-appletsrc` - Widget configurations
- All `kde*`, `plasma*`, `kwin*` configs

**KDE Applications & Settings:**
- `kglobalshortcutsrc` - Global keyboard shortcuts
- `khotkeysrc` - Custom shortcuts
- `ksmserverrc` - Session management
- `kscreenlockerrc` - Lockscreen settings
- `krunnerrc` - KRunner settings
- `plasmanotifyrc` - Notification settings
- `dolphinrc` - Dolphin file manager settings
- `konsolerc` - Konsole terminal settings

**Themes & Appearance:**
- `~/.local/share/plasma` - Plasma themes
- `~/.local/share/icons` - Icon themes
- `~/.local/share/color-schemes` - Color schemes
- `~/.local/share/aurorae` - Window decorations
- `~/.local/share/wallpapers` - Wallpapers
- `~/.config/gtk-3.0` and `gtk-4.0` - GTK theme integration
- `~/.config/fontconfig` - Font configuration

**Shell & Terminal:**
- `.bashrc`, `.bash_profile`, `.bash_aliases` - Bash configuration
- `~/.local/share/konsole` - Konsole profiles

### Prerequisites
- Git must be installed
- For full functionality, ensure `kbuildsycoca6` is available (part of KDE Frameworks)
- For theme/icon restoration, ensure the required theme packages are installed on the target machine

## Structure
```
kde-settings/
├── kde-sync.sh       # Unified import/export script
├── config/           # KDE configs, panels, widgets, fastfetch, GTK, fonts
├── local-share/      # Themes, icons, wallpapers, Konsole profiles, Dolphin, Klipper
├── bash/             # Bash configuration
└── README.md
```

## Troubleshooting

### Import Issues

**Panels or widgets don't appear correctly:**
- Log out completely and log back in
- Try re-applying your Global Theme from System Settings
- If using different screen resolution, manually adjust panel positions

**Themes or icons missing:**
- Ensure the theme/icon packages are installed: `sudo apt install <theme-package-name>`
- Check System Settings → Appearance to verify theme availability

**Konsole profiles not showing:**
- Restart Konsole after import
- Check if profiles exist in `~/.local/share/konsole/`

**Shortcuts not working:**
- Check System Settings → Shortcuts for conflicts
- Some shortcuts may conflict with new system-specific settings

**Permission errors:**
- The script attempts to fix ownership automatically
- If issues persist, manually run: `sudo chown -R $USER:$USER ~/.config ~/.local`

### Export Issues

**Git push fails:**
- Ensure you have write access to the repository
- Check your Git credentials are configured correctly
- Verify the REPO URL in the script matches your repository

**Missing files after export:**
- Check the export summary for file counts
- Some files may not exist if features aren't configured
- Review the script output for any error messages

### General Issues

**Script fails with "command not found":**
- Ensure Git is installed: `sudo apt install git`
- For KDE cache rebuild on Debian/Ubuntu: `sudo apt install kdelibs5-bin` (KDE 5) or check your distribution's package for `kbuildsycoca6` (KDE 6)

**Changes not taking effect:**
- Some changes require a full logout/login
- Try restarting Plasma: `kquitapp5 plasmashell && plasmashell &` (KDE 5) or `kquitapp6 plasmashell && plasmashell &` (KDE 6)

## License

This repository is personal configuration files and scripts. Feel free to reuse, adapt, or modify for your own setup.
