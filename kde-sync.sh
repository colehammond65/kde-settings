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

if [[ $# -ne 1 ]]; then
    usage
fi

case "$1" in
    -e)
        echo "Starting export..."

        rm -rf "$WORKDIR"
        mkdir -p "$WORKDIR/config" "$WORKDIR/local-share" "$WORKDIR/bash" "$WORKDIR/scripts"

        # KDE / Plasma configs
        cp -r ~/.config/kde* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/plasma* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/kwin* "$WORKDIR/config/" 2>/dev/null || true
        cp -r ~/.config/systemsettings* "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/plasmashellrc "$WORKDIR/config/" 2>/dev/null || true
        cp ~/.config/plasma-org.kde.plasma.desktop-appletsrc "$WORKDIR/config/" 2>/dev/null || true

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

        # fastfetch
        cp -r ~/.config/fastfetch "$WORKDIR/config/" 2>/dev/null || true

        # Include script itself
        cp "$0" "$WORKDIR/scripts/kde-sync.sh"

        echo "Export complete. Preparing Git repo..."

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
        sudo chown -R "$USER_NAME:$USER_NAME" ~/.config ~/.local ~/.bashrc 2>/dev/null || true

        # Rebuild KDE caches
        kbuildsycoca6 --noincremental

        echo "Import complete."
        echo "Log out and back in. Re-apply Global Theme if necessary."
        ;;

    *)
        usage
        ;;
esac
