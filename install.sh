#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
PACKAGES=(shell git nvim zed ghostty wezterm mise starship fish ssh tmux bruh)

echo "Stowing dotfiles from $DOTFILES_DIR to $HOME"

# Must be real directories: if ~/.ssh is missing, stow links the whole folder
# into this (public) repo, and a new private key would be written here.
mkdir -p "$HOME/.config" "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

for pkg in "${PACKAGES[@]}"; do
  echo "  stow $pkg"
  stow -t "$HOME" -d "$DOTFILES_DIR" "$pkg"
done

echo "Done. Restart your shell or run: source ~/.zshrc"
