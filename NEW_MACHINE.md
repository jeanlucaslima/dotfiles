# New Mac Setup

Step-by-step, in order. Steps marked **(manual)** can't be scripted — Apple
account sign-in and copying your SSH key both need a human in the loop.

1. **(manual)** Sign into the Mac App Store (System Settings → Apple ID).
   The Brewfile installs `mas`-managed apps (Keynote, Numbers,
   Xcode); skip this and that step just warns and moves on — see step 4.

2. Clone this repo over HTTPS (you have no SSH key registered yet):

   ```bash
   git clone https://github.com/jeanlucaslima/dotfiles.git
   cd dotfiles
   ```

3. Run the bootstrap script:

   ```bash
   ./bootstrap.sh
   ```

   It installs Homebrew, everything in `Brewfile` (CLI tools, casks, fonts,
   Mac App Store apps), Oh My Zsh, stows every dotfiles package into
   `$HOME`, and applies `macos-defaults.sh`.

4. If step 3 printed a `brew bundle` warning (usually the App Store apps
   from a skipped step 1), sign in now and re-run:

   ```bash
   brew bundle install --file=Brewfile
   ```

5. **(manual)** Put your SSH key at `~/.ssh/id_ed25519` (+ `.pub`). Copy it
   from your old Mac (`chmod 600 ~/.ssh/id_ed25519`), or create a new one:

   ```bash
   ssh-keygen -t ed25519 -C "$(git config user.email)"
   ```

   This one key file is used for GitHub auth (`ssh/.ssh/config`) and for
   commit/tag signing (`git/.gitconfig`).

6. If it's a new key, add its public half to
   `git/.config/git/allowed_signers` (`<email> ssh-ed25519 AAAA…`), or local
   signature verification (`git log --show-signature`) won't recognize it.

7. **(manual)** If it's a new key, add it to GitHub as both key types:

   ```bash
   gh auth refresh -s admin:ssh_signing_key
   gh ssh-key add ~/.ssh/id_ed25519.pub --type authentication
   gh ssh-key add ~/.ssh/id_ed25519.pub --type signing
   ```

8. Verify commit signing works:

   ```bash
   git commit --allow-empty -m "test" && git log --show-signature -1
   ```

9. Restart your shell (or `source ~/.zshrc`) to pick up the prompt,
   aliases, and completions.

10. **(manual)** Sign into Claude Code: run `claude` and log in. Credentials
    live in the macOS Keychain, not in this repo. The `claude` package
    symlinks your status line and seeds a sanitized `settings.json` (only if
    `~/.claude` has none yet). The live `~/.claude/settings.json` — including
    any `autoMode` environment — stays machine-local and is never committed.

11. **(manual)** Open Rectangle once (`open -a Rectangle`) and grant it
    Accessibility access when asked. It starts automatically at every login
    from then on: the `rectangle` package's LaunchAgent handles that, so
    there's no need to tick "Launch on login" in Rectangle's settings.

12. Ongoing maintenance: run `bruh` any time — it updates Homebrew, mas,
    mise, npm/bun/pnpm/yarn, rustup, pip, gem, etc. in one pass.
    `bruh --dry-run` previews, `bruh -h` lists steps.
