#!/usr/bin/env bash

set -Eeuo pipefail
trap 'echo "ERROR: Command failed at line $LINENO: $BASH_COMMAND" >&2' ERR

IS_WSL=false
if grep -qi microsoft /proc/version 2>/dev/null || [ -n "${WSL_DISTRO_NAME:-}" ]; then
    IS_WSL=true
    echo "=== Running in WSL environment ==="
else
    echo "=== Running in Bare-Metal environment ==="
fi

echo "--- Installing Rust ---"
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck disable=SC1091
    source "$HOME/.cargo/env"
else
    echo "WARNING: Rust environment file not found."
fi

echo "--- Installing Tauri CLI ---"
cargo install tauri-cli --locked

echo "--- Installing NVM ---"
curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.5/install.sh | bash
# Load NVM into current shell
export NVM_DIR="$HOME/.nvm"
# shellcheck disable=SC1091
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
echo "--- Installing Node.js ---"
nvm install 24
nvm use 24

echo "--- Installing Global Packages ---"
npm install -g pnpm@latest-11 typescript
pnpm add -D @tauri-apps/cli@latest

if [ "$IS_WSL" = false ]; then
    echo "--- Bare-Metal Detected: Installing GUI Apps & Flatpaks ---"
    echo "--> Installing Zed Editor"
    curl -fsSL https://zed.dev/install.sh | sh
    echo "--> Installing Brave Browser"
    curl -fsSL https://dl.brave.com/install.sh | sh
    echo "--> Configuring Flathub"
    flatpak remote-add --if-not-exists flathub \
        https://flathub.org/repo/flathub.flatpakrepo

    echo "--> Installing Flatpak Packages"
    APPS=(
        "com.belmoussaoui.Authenticator"
        "com.github.huluti.Coulr"
        "com.google.Chrome"
        "com.spotify.Client"
        "io.github.ra3xdh.qucs_s"
        "org.chromium.Chromium"
        "org.freecad.FreeCAD"
        "org.inkscape.Inkscape"
        "org.kde.haruna"
        "org.kde.krita"
        "org.kicad.KiCad"
        "org.onlyoffice.desktopeditors"
        "org.qbittorrent.qBittorrent"
        "org.videolan.VLC"
        "page.codeberg.impromptux.ytdl-gui"
    )

    for APP in "${APPS[@]}"; do
        echo
        echo "--> Installing: $APP"
        flatpak install --or-update -y flathub "$APP"
    done
    echo "--> Cleaning unused Flatpaks"
    flatpak uninstall --unused -y
else

    echo "--- WSL Detected: Skipping GUI Apps & Flatpaks ---"
fi
echo " All installations completed successfully!"
