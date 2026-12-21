#!/usr/bin/env bash
# Symlink this repo's Fish config into ~/.config/fish (macOS and Linux).
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$DOTFILES_DIR/fish/.config/fish"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$CONFIG_HOME/fish"

# Install Fish if missing
if ! command -v fish >/dev/null 2>&1; then
    case "$(uname -s)" in
        Darwin)
            if command -v brew >/dev/null 2>&1; then
                brew install fish
            else
                echo "Install Homebrew (https://brew.sh) or fish, then re-run." >&2
                exit 1
            fi
            ;;
        Linux)
            sudo apt-add-repository -y ppa:fish-shell/release-4
            sudo apt update
            sudo apt install -y fish
            ;;
    esac
fi

mkdir -p "$CONFIG_HOME"

# Already linked to this repo? Nothing to do.
if [ -L "$DEST" ] && [ "$(cd "$DEST" && pwd -P)" = "$(cd "$SRC" && pwd -P)" ]; then
    echo "✅ $DEST already links to $SRC"
    exit 0
fi

# Back up any existing config (directory or stale symlink)
if [ -e "$DEST" ] || [ -L "$DEST" ]; then
    BACKUP="$DEST.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$BACKUP"
    echo "📦 Backed up existing config to $BACKUP"
    for f in "$BACKUP"/env.fish "$BACKUP"/*.secret.fish "$BACKUP"/conf.d/*.secret.fish; do
        [ -e "$f" ] && echo "   ⚠️  Copy local-only file back if you still need it: $f"
    done
fi

ln -sfn "$SRC" "$DEST"
echo "✅ Linked $DEST -> $SRC"
echo "Next: start fish and run 'fisher update' to install plugins."
