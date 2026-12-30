# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME=""

plugins=(mix codex)

source $ZSH/oh-my-zsh.sh

export EDITOR='nvim'
export VISUAL='nvim'

# NOTE: do not run compinit here. oh-my-zsh already runs it above with a
# host+version-keyed dump that self-heals on zsh upgrades or fpath changes
# (see oh-my-zsh.sh). A second bare `compinit` writes a non-versioned
# ~/.zcompdump that goes stale across zsh upgrades, which is what caused the
# intermittent `_main_complete: function definition file not found` errors.

eval "$(mise activate zsh)"
eval "$(zoxide init zsh)"

[ -f ~/.fzf.zsh ] && source ~/.fzf.zsh
### --- Completions & Plugins (post-OMZ) ---
# Make sure Homebrew is first in PATH (Apple Silicon)
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin:$PATH"

# Use Homebrew curl instead of macOS system curl
export PATH="/opt/homebrew/opt/curl/bin:$PATH"

# Postgres.app CLI tools (psql, pg_dump, ...). Set here rather than relying on
# /etc/paths.d/postgresapp, which lives outside this repo and can disappear.
# Appended so its bundled extras (gdal, proj, ...) don't shadow other installs.
export PATH="$PATH:/Applications/Postgres.app/Contents/Versions/latest/bin"

# Autosuggestions (type-ahead, accept with →)
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'     # subtle gray

# fzf completion & keybindings (Ctrl-R popup)
# Use the hardcoded Homebrew prefix (matches the rest of this file) instead of
# forking `brew --prefix` — brew is a Ruby script and each call costs ~30ms.
[ -f /opt/homebrew/opt/fzf/shell/key-bindings.zsh ] && source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
[ -f /opt/homebrew/opt/fzf/shell/completion.zsh ] && source /opt/homebrew/opt/fzf/shell/completion.zsh

# Make fzf appear as a small popup at the bottom
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border --info=inline'
# Optional: tweak the Ctrl-R history view
export FZF_CTRL_R_OPTS='--exact --keep-right --no-mouse --preview-window=down,3,wrap --bind=ctrl-y:accept'

# Starship prompt
eval "$(starship init zsh)"

# Transient prompt — collapse previous prompts to ❯
[ -f /opt/homebrew/share/zsh-transient-prompt/transient-prompt.zsh-theme ] && \
  source /opt/homebrew/share/zsh-transient-prompt/transient-prompt.zsh-theme && \
  TRANSIENT_PROMPT_TRANSIENT_PROMPT="$(starship module character)"

# Syntax highlighting should be last
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Smarter completion behavior
setopt AUTO_LIST AUTO_MENU COMPLETE_IN_WORD
bindkey '^I' expand-or-complete         # Tab completes
# Arrow up/down search history by prefix. Bind BOTH the normal (^[[A) and
# application-cursor-mode (^[OA) sequences — terminals flip zle into app mode
# during line editing, so the up arrow often sends ^[OA. Binding only ^[[A left
# ^[OA on OMZ's default up-line-or-beginning-search, which autosuggest wraps and
# whose autoload file vanishes after a zsh upgrade (intermittent "function
# definition file not found"). terminfo covers whatever this terminal actually sends.
bindkey '^[[A' up-line-or-search
bindkey '^[[B' down-line-or-search
bindkey '^[OA' up-line-or-search
bindkey '^[OB' down-line-or-search
[[ -n "${terminfo[kcuu1]}" ]] && bindkey "${terminfo[kcuu1]}" up-line-or-search
[[ -n "${terminfo[kcud1]}" ]] && bindkey "${terminfo[kcud1]}" down-line-or-search

# Use fd for fzf file finding
export FZF_DEFAULT_COMMAND='fd --type f --hidden --follow --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --follow --exclude .git'

export ERL_AFLAGS="-kernel shell_history enabled"

export PATH="$HOME/.local/bin:$PATH"
[ -f "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# Aliases
alias cat="bat --paging=never"
alias catp="bat"
alias list="eza --icons -l --git --smart-group"
alias la="eza --icons -la --git --smart-group"
alias lt="eza --icons -l --git --smart-group --tree --level=2"

# Navigation
alias ..="cd .."
alias ...="cd ../.."

# Git shortcuts
alias g="git"
alias gs="git status -sb"
alias gd="git diff"
alias gl="git log --oneline --graph --decorate -20"
alias gp="git push"
alias gpl="git pull"

# npm shortcuts
alias nrd="npm run dev"

# AI CLIs
alias c="claude"
alias o="codex"
compdef _codex o

# Claude Code "Code Mode" (experimental): on by default in every shell.
# `codemode off` / `codemode on` flips it for all shells at once (a marker file,
# re-read before each prompt); bare `codemode` shows the state. Only Claude
# sessions started after a flip are affected. The starship prompt shows a
# "code mode" badge while it's on.
_CODEMODE_OFF_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/claude/code-mode-off"
_codemode_sync() {
  if [[ -e "$_CODEMODE_OFF_FILE" ]]; then
    unset CLAUDE_CODE_EXPERIMENTAL_CODE_MODE
  else
    export CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1
  fi
}
_codemode_sync
autoload -Uz add-zsh-hook
add-zsh-hook precmd _codemode_sync
codemode() {
  case "$1" in
    on)  rm -f "$_CODEMODE_OFF_FILE" ;;
    off) mkdir -p "${_CODEMODE_OFF_FILE:h}" && : > "$_CODEMODE_OFF_FILE" ;;
    ""|status) ;;
    *) echo "usage: codemode [on|off|status]"; return 1 ;;
  esac
  _codemode_sync
  if [[ "$CLAUDE_CODE_EXPERIMENTAL_CODE_MODE" == 1 ]]; then
    echo "Code Mode: on"
  else
    echo "Code Mode: off"
  fi
  [[ "$1" == on || "$1" == off ]] && echo "(new claude sessions only; running ones keep their mode)"
  return 0
}

# Desktop notification when a command that ran 10s+ finishes, via OSC 777.
# WezTerm only shows it if you're not looking at that pane
# (notification_handling); Ghostty has this built in (notify-on-command-finish).
if [[ "$TERM_PROGRAM" == WezTerm ]]; then
  zmodload zsh/datetime
  _notify_skip=(nvim vim claude codex amp ssh less man top htop btop tmux)
  _notify_preexec() { local -a w=(${(z)1}); _notify_start=$EPOCHSECONDS; _notify_cmd=$w[1]; }
  _notify_precmd() {
    local st=$?
    [[ -z $_notify_start ]] && return
    local dur=$(( EPOCHSECONDS - _notify_start ))
    unset _notify_start
    (( dur < 10 )) && return
    (( ${_notify_skip[(Ie)$_notify_cmd]} )) && return
    local result="done"; (( st )) && result="failed ($st)"
    printf '\e]777;notify;%s;%s\e\\' "$_notify_cmd $result" "after ${dur}s in ${PWD/#$HOME/~}"
  }
  add-zsh-hook preexec _notify_preexec
  add-zsh-hook precmd _notify_precmd
fi

# boo: how to use Ghostty (it's a ghost). Shortcut searches read the bindings
# Ghostty has actually loaded, so they stay right when the config changes.
# `boo help` lists the topics.
boo() {
  local g=/Applications/Ghostty.app/Contents/MacOS/ghostty
  [[ -n $GHOSTTY_BIN_DIR ]] && g=$GHOSTTY_BIN_DIR/ghostty
  local topic=$1; (( $# )) && shift
  case $topic in
    '')
      print -P "%B%F{blue}Tabs%f%b
  %F{yellow}cmd+t%f               new tab          %F{yellow}cmd+1..9%f          go to tab
  %F{yellow}cmd+shift+[ / ]%f     prev / next tab  %F{yellow}cmd+w%f             close
%B%F{blue}Splits%f%b
  %F{yellow}cmd+shift+enter%f     split right      %F{yellow}cmd+shift+-%f       split down
  %F{yellow}cmd+[ / ]%f           prev / next      %F{yellow}cmd+opt+arrows%f    move by direction
  %F{yellow}cmd+ctrl+arrows%f     resize           %F{yellow}cmd+ctrl+=%f        equalize
  %F{yellow}ctrl+shift+z%f        zoom on/off
%B%F{blue}Scrollback%f%b
  %F{yellow}cmd+shift+up/down%f   jump between prompts
  %F{yellow}cmd+f%f               search           %F{yellow}cmd+k%f             clear screen
%B%F{blue}Other%f%b
  %F{yellow}cmd+shift+p%f         command palette (find anything)
  %F{yellow}cmd+shift+,%f         reload config    %F{yellow}cmd+,%f             open config

%F{8}More: boo tips · boo <word> (e.g. boo split) · boo help%f"
      ;;
    help|-h|--help)
      print -P "%Bboo%b              cheat sheet
%Bboo tips%b         features worth knowing
%Bboo <word>%b       find shortcuts, e.g. boo split · boo font · boo cmd+shift
%Bboo all%b          every shortcut Ghostty has
%Bboo opt <name>%b   explain a config option, e.g. boo opt background-opacity
%Bboo edit%b         open the Ghostty config (reload after with cmd+shift+,)"
      ;;
    tips)
      print -P "%B%F{blue}Worth knowing%f%b
  • Click anywhere in your prompt to move the cursor there
  • %F{yellow}cmd+click%f a URL to open it
  • Closed a tab or split by mistake? %F{yellow}cmd+z%f within 5s brings it back
  • %F{yellow}cmd+shift+j%f saves the screen + scrollback to a file and pastes its path
    (handy for handing a long output to Claude)
  • %F{yellow}cmd+e%f searches for the selected text
  • %F{yellow}cmd+= / cmd+- / cmd+0%f bigger / smaller / reset font
  • Drag a tab out of the window to make it its own window
  • A 10s+ command finishing in a tab you're not looking at sends a notification
  • %F{yellow}cmd+opt+i%f opens the inspector (keys, fonts, escape codes)"
      ;;
    all) _boo_binds "$g" '' ;;
    opt|option)
      if [[ -z $1 ]]; then
        echo "usage: boo opt <name>   e.g. boo opt background-opacity"
        return 1
      fi
      if "$g" +show-config --default --docs 2>/dev/null | awk -v k="$1" '
          /^#/ { buf = buf substr($0, 3) "\n"; next }
          $1 == k && $2 == "=" { printf "%s\ndefault: %s\n", buf, $0; found = 1 }
          { buf = "" }
          END { exit !found }'; then
        local mine=$("$g" +show-config 2>/dev/null | grep -- "^$1 = ")
        print -P "%F{green}yours:   %f$mine"
      else
        echo "No option '$1'. Options containing it:"
        "$g" +show-config --default 2>/dev/null | awk -F' = ' '{print "  " $1}' | sort -u | grep -i -- "$1"
      fi
      ;;
    edit|config)
      local ed=$EDITOR; [[ -z $ed ]] && ed=nvim
      $ed ~/.config/ghostty/config
      ;;
    *)
      local q=$topic; (( $# )) && q="$q $*"
      _boo_binds "$g" "$q" || print -P "No shortcut matches '$q'. Try %F{yellow}cmd+shift+p%f and type it, or %Bboo opt $q%b."
      ;;
  esac
}
_boo_binds() {
  "$1" +list-keybinds 2>/dev/null |
    sed -nE 's/^keybind = ([^=]*=?)=(.*)$/\1	\2/p' |
    awk -F'\t' -v q="$2" '{
      t = $1; a = $2
      gsub(/super/, "cmd", t); gsub(/alt/, "opt", t); gsub(/arrow_/, "", t)
      sub(/:/, ": ", a); gsub(/_/, " ", a)
      if (q == "" || index(tolower(t " " a), tolower(q))) {
        printf "  \033[33m%-24s\033[0m %s\n", t, a; n++
      }
    } END { exit !n }'
}
(( $+functions[compdef] )) && { _boo() { _values topic help tips all opt edit }; compdef _boo boo; }

# Quick config editing
alias zshrc="$EDITOR ~/.zshrc"

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
