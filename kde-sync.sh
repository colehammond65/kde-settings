#!/usr/bin/env bash
set -e

# ====== CONFIG ======
REPO="https://github.com/colehammond65/kde-settings.git"
BRANCH="main"
WORKDIR="$HOME/kde-dotfiles-temp"
CLONE_DIR="$HOME/kde-dotfiles"
# ====================

usage() {
    echo "Usage: $0 -e|-i"
    echo "  -e    Export KDE/Bash setup to Git repo"
    echo "  -i    Import KDE/Bash setup from Git repo"
    exit 1
}

check_dependencies() {
    local missing_deps=()
    
    # Check for required commands
    if ! command -v git &> /dev/null; then
        missing_deps+=("git")
    fi
    
    if ! command -v kbuildsycoca6 &> /dev/null; then
        echo "Warning: kbuildsycoca6 not found. Cache rebuild will be skipped."
    fi
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        echo "Error: Missing required dependencies: ${missing_deps[*]}"
        echo "Please install the missing packages and try again."
        exit 1
    fi
}

machine_agnostic_warning() {
    cat << 'EOF'

====== IMPORTANT NOTES ======
This script backs up your KDE Plasma settings, but some settings are machine-specific:

1. Screen Resolution & Monitor Layout: Panel positions and widget placements 
   may need adjustment on machines with different displays.

2. Device-Specific Settings: Input device configurations (touchpad, mouse) 
   are hardware-specific and may not apply correctly.

3. Paths: While the script uses relative paths where possible, some absolute 
   paths in configs may need manual correction.

4. KWin Effects: GPU-specific settings may need adjustment based on hardware.

5. Theme Packages: Ensure all custom themes, icons, and fonts are installed 
   on the target machine before importing.

After importing, you may need to:
- Log out and log back in
- Re-apply your Global Theme from System Settings
- Manually adjust panel positions for your screen layout
- Reconfigure input device settings
============================

EOF
}

if [[ $# -ne 1 ]]; then
    usage
fi

check_dependencies

case "$1" in
    -e)
        echo "Starting export..."
        machine_agnostic_warning

        rm -rf "$WORKDIR"
        mkdir -p "$WORKDIR/config" "$WORKDIR/local-share" "$WORKDIR/bash" "$WORKDIR/scripts"

        # KDE / Plasma configs
        cp -r ~/.config/kde* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/plasma* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/kwin* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/systemsettings* "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/plasmashellrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc "$WORKDIR/config/" 2>/dev/null || true
        
        # KDE shortcuts and hotkeys
        cp ~/.config/kglobalshortcutsrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/khotkeysrc "$WORKDIR/config/" 2>/dev/null || true
        
        # KDE session and system settings
        cp ~/.config/ksmserverrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/kscreenlockerrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/krunnerrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/plasmanotifyrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/klaunchrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/kcminputrc "$WORKDIR/config/" 2>/dev/null || true
        
        # Dolphin file manager
        cp ~/.config/dolphinrc "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.local/share/dolphin "$WORKDIR/local-share/" 2>/dev/null || true
        
        # Klipper (clipboard manager)
        cp -r ~/.local/share/klipper "$WORKDIR/local-share/" 2>/dev/null || true

        # Konsole
        cp -r ~/.local/share/konsole "$WORKDIR/local-share/" 2>/dev/null || true
        cp ~/.config/konsolerc "$WORKDIR/config/" 2>/dev/null || true

        # Themes / visuals
        cp -r ~/.local/share/plasma "$WORKDIR/local-share/" 2>/dev/null || true
        cp -r ~/.local/share/icons "$WORKDIR/local-share/" 2>/dev/null || true
        cp -r ~/.local/share/color-schemes "$WORKDIR/local-share/" 2>/dev/null || true
        cp -r ~/.local/share/aurorae "$WORKDIR/local-share/" 2>/dev/null || true
        mkdir -p "$WORKDIR/local-share/wallpapers"
        cp -r ~/.local/share/wallpapers/* "$WORKDIR/local-share/wallpapers/" 2>/dev/null || true

        # Bash
        cp ~/.bashrc "$WORKDIR/bash/bashrc" 2>/dev/null || true
        cp ~/.bash_profile "$WORKDIR/bash/bash_profile" 2>/dev/null || true
        cp ~/.bash_aliases "$WORKDIR/bash/bash_aliases" 2>/dev/null || true
        
        # GTK theme integration
        cp -r ~/.config/gtk-3.0 "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/gtk-4.0 "$WORKDIR/config/" 2>/dev/null || true
        
        # Font configuration
        cp -r ~/.config/fontconfig "$WORKDIR/config/" 2>/dev/null || true

        # fastfetch
        cp -r ~/.config/fastfetch "$WORKDIR/config/" 2>/dev/null || true

        # Include script itself
        cp "$0" "$WORKDIR/scripts/kde-sync.sh"

        echo "Export complete. Preparing Git repo..."
        
        # Count exported files for verification
        echo "Exported files summary:"
        echo "  - Config files: $(find "$WORKDIR/config" -type f 2>/dev/null | wc -l)"
        echo "  - Local share items: $(find "$WORKDIR/local-share" -type f 2>/dev/null | wc -l)"
        echo "  - Bash configs: $(find "$WORKDIR/bash" -type f 2>/dev/null | wc -l)"

        # Initialize repo if needed
        cd "$WORKDIR"
        if [[ ! -d ".git" ]]; then
            git init
            git remote add origin "$REPO"
            git checkout -b "$BRANCH"
        fi

        git add .
        git commit -m "KDE & Bash update: $(date +'%Y-%m-%d %H:%M:%S')" || true
        git push origin "$BRANCH"
        cd ..

        echo "Dotfiles pushed to $REPO"
        ;;

    -i)
        echo "Starting import..."
        machine_agnostic_warning

        if [[ -d "$CLONE_DIR/.git" ]]; then
            echo "Updating existing repo..."
            cd "$CLONE_DIR"
            git pull origin "$BRANCH"
        else
            echo "Cloning repo..."
            git clone --branch "$BRANCH" "$REPO" "$CLONE_DIR"
        fi

        # Copy config
        cp -r "$CLONE_DIR/config/." ~/.config/
        cp -r "$CLONE_DIR/local-share/." ~/.local/share/
        cp "$CLONE_DIR/bash/bashrc" ~/.bashrc 2>/dev/null || true
        cp "$CLONE_DIR/bash/bash_profile" ~/.bash_profile 2>/dev/null || true
        cp "$CLONE_DIR/bash/bash_aliases" ~/.bash_aliases 2>/dev/null || true

        # Ownership
        USER_NAME="$(whoami)"
        sudo chown -R "$USER_NAME:$USER_NAME" ~/.config ~/.local ~/.bashrc ~/.bash_profile ~/.bash_aliases 2>/dev/null || true

        # Rebuild KDE caches
        if command -v kbuildsycoca6 &> /dev/null; then
            echo "Rebuilding KDE caches..."
            kbuildsycoca6 --noincremental
        else
            echo "Warning: kbuildsycoca6 not found. KDE caches not rebuilt."
            echo "You may need to log out and back in for changes to take effect."
        fi

        echo "Import complete."
        echo ""
        echo "Imported files summary:"
        echo "  - KDE config files: $(find ~/.config -maxdepth 1 \( -name 'kde*' -o -name 'plasma*' -o -name 'kwin*' -o -name 'dolphinrc' -o -name 'konsolerc' -o -name 'kglobalshortcutsrc' -o -name 'krunnerrc' \) 2>/dev/null | wc -l)"
        echo "  - Bash config files: $(find ~ -maxdepth 1 \( -name '.bashrc' -o -name '.bash_profile' -o -name '.bash_aliases' \) 2>/dev/null | wc -l)"
        echo ""
        echo "Next steps:"
        echo "1. Log out and log back in"
        echo "2. Re-apply your Global Theme from System Settings if necessary"
        echo "3. Adjust panel positions if using different screen resolution"
        echo "4. Verify all custom themes and icons are displayed correctly"
        ;;

    *)
        usage
        ;;
esac
