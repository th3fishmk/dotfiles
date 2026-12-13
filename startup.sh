#!/usr/bin/env bash

set -Eeuo pipefail

echo "Configuring system name..."
RENAME_CHOICE=""
read -rp "Do you want to rename this computer? (y/N): " RENAME_CHOICE
RENAME_CHOICE=$(printf '%s' "$RENAME_CHOICE" | tr '[:upper:]' '[:lower:]')

if [[ "$RENAME_CHOICE" == "y" || "$RENAME_CHOICE" == "yes" ]]; then
    INPUT_HOSTNAME=""
    read -rp "Enter the new hostname (e.g., fedora-desktop): " INPUT_HOSTNAME

    NEW_HOSTNAME=$(printf '%s' "$INPUT_HOSTNAME" | tr '[:upper:]' '[:lower:]' | tr ' _' '-')

    if [[ -z "$NEW_HOSTNAME" ]]; then
        echo "Hostname was left blank. Skipping configuration."
    elif [[ ! "$NEW_HOSTNAME" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] || [ "${#NEW_HOSTNAME}" -gt 63 ]; then
        echo "Invalid hostname. Please use letters, numbers, and hyphens." >&2
        exit 1
    else
        echo "Setting hostname to: $NEW_HOSTNAME"
        sudo hostnamectl set-hostname "$NEW_HOSTNAME"

        if ! grep -qE "^127\.0\.0\.1[[:space:]].*\b${NEW_HOSTNAME}\b" /etc/hosts; then
            echo "Updating /etc/hosts file..."
            printf '127.0.0.1 %s\n' "$NEW_HOSTNAME" | sudo tee -a /etc/hosts >/dev/null
        fi
    fi
else
    echo "Skipping hostname configuration, keeping default or current."
fi

if ! command -v git &>/dev/null; then
    echo "Git not found. Installing Git..."

    if command -v dnf &>/dev/null; then
        sudo dnf install -y git
    elif command -v apt &>/dev/null; then
        sudo apt update
        sudo apt install -y git
    else
        echo "Error: Neither dnf nor apt package manager was found to install Git." >&2
        exit 1
    fi
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

if [[ -d "$SCRIPT_DIR/fedora" && -d "$SCRIPT_DIR/bin" && -d "$SCRIPT_DIR/configs" ]]; then
    DOTFILES_DIR="$SCRIPT_DIR"
else
    DOTFILES_DIR="$HOME/.dotfiles"
fi

if [ ! -d "$DOTFILES_DIR" ]; then
    echo "Cloning repository to local environment..."
    git clone "https://github.com/th3fishMk/dotfiles.git" "$DOTFILES_DIR"
elif [ ! -d "$DOTFILES_DIR/.git" ]; then
    echo "Error: $DOTFILES_DIR exists but is not a Git repository." >&2
    exit 1
fi

BASHRC="$HOME/.bashrc"
BASHRC_LINE='[ -f "$HOME/.dotfiles/bash/.bashrc" ] && source "$HOME/.dotfiles/bash/.bashrc"'

if ! grep -qFx "$BASHRC_LINE" "$BASHRC" 2>/dev/null; then
    printf '%s\n' "$BASHRC_LINE" >>"$BASHRC"
fi

echo "Figuring out which install script to run..."

if command -v dnf &>/dev/null; then
    DISTRO="fedora"
    INSTALL_SCRIPT="$DOTFILES_DIR/fedora/installs.sh"
elif command -v apt &>/dev/null; then
    DISTRO="ubuntu"
    INSTALL_SCRIPT="$DOTFILES_DIR/ubuntu/installs.sh"
else
    echo "Error: Unable to detect supported package manager (dnf/apt)." >&2
    exit 1
fi

if [ -f "$INSTALL_SCRIPT" ]; then
    echo "Running installation script: $INSTALL_SCRIPT"
    bash "$INSTALL_SCRIPT"
else
    echo "Error: Installation script not found at $INSTALL_SCRIPT" >&2
    exit 1
fi

echo "Finished installing distro-specific packages."

if [[ "$DISTRO" == "fedora" ]]; then
    echo
    INSTALL_OTHERS=""
    read -rp "Do you want to install additional Fedora software? (y/N): " INSTALL_OTHERS
    INSTALL_OTHERS=$(printf '%s' "$INSTALL_OTHERS" | tr '[:upper:]' '[:lower:]')

    if [[ "$INSTALL_OTHERS" == "y" || "$INSTALL_OTHERS" == "yes" ]]; then
        OTHERS_SCRIPT="$DOTFILES_DIR/fedora/others.sh"

        if [ -f "$OTHERS_SCRIPT" ]; then
            echo "Installing additional Fedora software..."
            bash "$OTHERS_SCRIPT"
        else
            echo "Error: Additional software script not found at $OTHERS_SCRIPT" >&2
            exit 1
        fi
    else
        echo "Skipping additional Fedora software."
    fi
fi

echo
CONFIGURE_GIT=""
read -rp "Do you want to configure Git? (y/N): " CONFIGURE_GIT
CONFIGURE_GIT=$(printf '%s' "$CONFIGURE_GIT" | tr '[:upper:]' '[:lower:]')

if [[ "$CONFIGURE_GIT" == "y" || "$CONFIGURE_GIT" == "yes" ]]; then
    GIT_CONFIGURE="$DOTFILES_DIR/configs/git-configure"

    if [ -f "$GIT_CONFIGURE" ]; then
        echo "Configuring Git..."
        bash "$GIT_CONFIGURE"
    else
        echo "Error: Git configuration script not found at $GIT_CONFIGURE" >&2
        exit 1
    fi
else
    echo "Skipping Git configuration."
fi

echo "Finished configuring Git."

GLOB_INSTALLS="$DOTFILES_DIR/bin/glob-installs.sh"

if [ -f "$GLOB_INSTALLS" ]; then
    echo "Executing: $GLOB_INSTALLS"
    bash "$GLOB_INSTALLS"
else
    echo "Error: glob script not found at: $GLOB_INSTALLS" >&2
    exit 1
fi

echo "Finished installing globs."
