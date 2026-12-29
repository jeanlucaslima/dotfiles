#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
PACKAGES=(shell git nvim zed ghostty wezterm mise starship fish ssh tmux bruh claude rectangle)

echo "Stowing dotfiles from $DOTFILES_DIR to $HOME"

# Must be real directories: if one is missing, stow links the whole folder
# into this (public) repo, and a new private key (~/.ssh), installed tool
# (~/.local/bin), Claude Code transcript/session key (~/.claude) or another
# app's launch agent (~/Library/LaunchAgents) would be written here.
mkdir -p "$HOME/.config" "$HOME/.ssh" "$HOME/.local/bin" "$HOME/.claude" \
  "$HOME/Library/LaunchAgents"
chmod 700 "$HOME/.ssh"

for pkg in "${PACKAGES[@]}"; do
  echo "  stow $pkg"
  if [[ "$pkg" == claude ]]; then
    # ~/.claude holds runtime state Claude Code writes (skills/, caches), so
    # --no-folding links tracked files individually and never folds a subdir.
    # settings.json is NOT symlinked: Claude Code rewrites it (clobbering a
    # symlink) and the live copy holds the private autoMode block, which must
    # stay out of this public repo. Instead the sanitized copy is seeded only
    # when ~/.claude has no settings.json yet; an existing file is left alone.
    stow --no-folding --ignore='settings\.json' -t "$HOME" -d "$DOTFILES_DIR" "$pkg"
    [[ -f "$HOME/.claude/settings.json" ]] || \
      cp "$DOTFILES_DIR/claude/.claude/settings.json" "$HOME/.claude/settings.json"
  else
    stow -t "$HOME" -d "$DOTFILES_DIR" "$pkg"
  fi
done

echo "Done. Restart your shell or run: source ~/.zshrc"
