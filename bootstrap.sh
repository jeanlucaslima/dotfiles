#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "==> Bootstrapping macOS from $DOTFILES_DIR"

# 1. Install Homebrew
if ! command -v brew &>/dev/null; then
  echo "==> Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  echo "==> Homebrew already installed"
fi
# A fresh install isn't on PATH yet in this shell.
if ! command -v brew &>/dev/null; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# 2. Install Brewfile dependencies
BREW_BUNDLE_FAILED=0
if [ -f "$DOTFILES_DIR/Brewfile" ]; then
  echo "==> Installing Brewfile dependencies..."
  # Don't let this abort the whole bootstrap: the Brewfile's `mas` entries
  # fail if you haven't signed into the App Store yet, which would otherwise
  # take Oh My Zsh, stow, and macOS defaults down with it (set -e).
  if ! brew bundle install --file="$DOTFILES_DIR/Brewfile"; then
    BREW_BUNDLE_FAILED=1
    echo "==> WARNING: brew bundle install reported failures (commonly Mac App"
    echo "   Store apps when you're not signed in yet — System Settings > Apple"
    echo "   ID). Sign in and re-run: brew bundle install --file=\"$DOTFILES_DIR/Brewfile\""
  fi
else
  echo "==> No Brewfile found, skipping brew bundle"
fi

# 2b. OpenMono fonts (no Homebrew cask yet) — https://openmono.com
if ! ls "$HOME/Library/Fonts"/OpenMonoNerd-Regular.ttf &>/dev/null; then
  echo "==> Installing OpenMono + OpenMono Nerd fonts..."
  OPENMONO_TMP="$(mktemp -d)"
  # Per-family assets are versioned (OpenMono-1.001.zip), so resolve the latest tag first.
  OPENMONO_VER="$(curl -fsSI https://github.com/anomalyco/openmono/releases/latest |
    awk -F/ 'tolower($1) ~ /^location:/ {print $NF}' | tr -d '\r' | sed 's/^v//')"
  for fam in OpenMono OpenMonoNerd; do
    curl -fsSL -o "$OPENMONO_TMP/$fam.zip" \
      "https://github.com/anomalyco/openmono/releases/download/v$OPENMONO_VER/$fam-$OPENMONO_VER.zip" ||
      echo "   WARNING: couldn't download $fam"
  done
  unzip -oq "$OPENMONO_TMP/OpenMono.zip" -d "$OPENMONO_TMP" 2>/dev/null || true
  unzip -oq "$OPENMONO_TMP/OpenMonoNerd.zip" -d "$OPENMONO_TMP" 2>/dev/null || true
  find "$OPENMONO_TMP" -path '*/ttf/*.ttf' -exec cp {} "$HOME/Library/Fonts/" \;
  rm -rf "$OPENMONO_TMP"
else
  echo "==> OpenMono fonts already installed"
fi

# 3. Install Oh My Zsh
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  echo "==> Installing Oh My Zsh..."
  # KEEP_ZSHRC: otherwise it writes a ~/.zshrc that makes stow abort on conflict.
  KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
else
  echo "==> Oh My Zsh already installed"
fi

# 4. Stow all packages
echo "==> Stowing dotfiles..."
"$DOTFILES_DIR/install.sh"

# 5. Apply macOS defaults
echo "==> Applying macOS defaults..."
"$DOTFILES_DIR/macos-defaults.sh"

# 6. SSH key reminder
# ssh/.ssh/config and git/.gitconfig (just stowed) use a plain on-disk key at
# ~/.ssh/id_ed25519 for both GitHub auth and commit/tag signing.
if [ ! -f "$HOME/.ssh/id_ed25519" ]; then
  echo ""
  echo "==> NOTE: no SSH key at ~/.ssh/id_ed25519 — git push and commit/tag signing"
  echo "   need one:"
  echo "     1. Copy id_ed25519 + id_ed25519.pub from your old Mac into ~/.ssh"
  echo "        (chmod 600 ~/.ssh/id_ed25519), or create a new one:"
  echo "          ssh-keygen -t ed25519 -C \"\$(git config user.email)\""
  echo "     2. Add it to GitHub as both key types:"
  echo "          gh auth refresh -s admin:ssh_signing_key"
  echo "          gh ssh-key add ~/.ssh/id_ed25519.pub --type authentication"
  echo "          gh ssh-key add ~/.ssh/id_ed25519.pub --type signing"
  echo "     3. New key? Add it to git/.config/git/allowed_signers so"
  echo "        git log --show-signature recognizes it."
  echo "   Until then, git commit/tag will fail to sign."
fi

echo ""
if [ "$BREW_BUNDLE_FAILED" -eq 1 ]; then
  echo "==> Bootstrap finished with warnings — see the brew bundle notice above."
else
  echo "==> Bootstrap complete!"
fi
echo "   Restart your shell or run: source ~/.zshrc"
