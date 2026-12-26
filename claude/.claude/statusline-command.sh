#!/bin/bash
# Claude Code statusline mirroring ~/.config/starship.toml (tokyonight palette).
# Segments (left to right), matching the starship prompt's order/spirit:
#   os icon -> directory -> git branch/status -> language versions -> model -> context window -> time

input=$(cat)

# one jq call for every stdin field; \x1f is a non-whitespace delimiter so empty fields survive `read`
IFS=$'\x1f' read -r cwd model ctx_used ctx_remaining five_pct five_reset week_pct week_reset \
  cost_usd dur_ms lines_added lines_removed < <(echo "$input" | jq -r '[
    (.workspace.current_dir // ""),
    (.model.display_name // ""),
    (.context_window.used_percentage // ""),
    (.context_window.remaining_percentage // ""),
    (.rate_limits.five_hour.used_percentage // ""),
    (.rate_limits.five_hour.resets_at // ""),
    (.rate_limits.seven_day.used_percentage // ""),
    (.rate_limits.seven_day.resets_at // ""),
    (.cost.total_cost_usd // ""),
    (.cost.total_duration_ms // ""),
    (.cost.total_lines_added // ""),
    (.cost.total_lines_removed // "")
  ] | map(tostring) | join("\u001f")')

RESET='\033[0m'
BLUE='\033[34m'
GREEN='\033[32m'
CYAN='\033[36m'
MAGENTA='\033[35m'
RED='\033[31m'
YELLOW='\033[33m'
GRAY='\033[90m'

# --- os segment ---
case "$(uname -s)" in
  Darwin) os_icon="" ;;
  Linux) os_icon="🐧" ;;
  *) os_icon="" ;;
esac

# --- directory segment (abbreviate all but the last path component, like starship's custom.dir) ---
dir_display=$(echo "$cwd" | sed "s|^$HOME|~|" | awk -F/ '{for(i=1;i<NF;i++) printf "%s/", substr($i,1,1); print $NF}')

# --- git branch + status segment ---
git_segment=""
if git -C "$cwd" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --short HEAD 2>/dev/null || git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  porcelain=$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)
  counts=$(echo "$porcelain" | awk '
    {
      x = substr($0,1,1); y = substr($0,2,1)
      if (x == "?" && y == "?") { u++; next }
      if (x == "D" || y == "D") { d++ }
      if (x != " " && x != "?") { s++ }
      if (y == "M") { m++ }
    }
    END { print s+0, m+0, u+0, d+0 }
  ')
  staged=$(echo "$counts" | awk '{print $1}')
  modified=$(echo "$counts" | awk '{print $2}')
  untracked=$(echo "$counts" | awk '{print $3}')
  deleted=$(echo "$counts" | awk '{print $4}')

  status_str=""
  [ "${staged:-0}" -gt 0 ] && status_str="${status_str}+${staged} "
  [ "${modified:-0}" -gt 0 ] && status_str="${status_str}!${modified} "
  [ "${untracked:-0}" -gt 0 ] && status_str="${status_str}?${untracked} "
  [ "${deleted:-0}" -gt 0 ] && status_str="${status_str}✘${deleted} "

  ab=$(git -C "$cwd" --no-optional-locks rev-list --left-right --count '@{upstream}...HEAD' 2>/dev/null)
  if [ -n "$ab" ]; then
    behind=$(echo "$ab" | awk '{print $1}')
    ahead=$(echo "$ab" | awk '{print $2}')
    [ "${ahead:-0}" -gt 0 ] && status_str="${status_str}⇡${ahead} "
    [ "${behind:-0}" -gt 0 ] && status_str="${status_str}⇣${behind} "
  fi

  git_segment=$(printf "${GREEN} %s %s${RESET}" "$branch" "$status_str")
fi

# --- language/runtime version segments (only shown when the project uses them, like starship) ---
lang_segment=""
add_lang() {
  # add_lang <color> <symbol> <version>
  local color="$1" symbol="$2" version="$3"
  lang_segment="${lang_segment}$(printf "${color} %s %s${RESET}" "$symbol" "$version")"
}

[ -f "$cwd/package.json" ] && command -v node >/dev/null 2>&1 && add_lang "$CYAN" "" "$(node --version)"
[ -f "$cwd/Cargo.toml" ] && command -v rustc >/dev/null 2>&1 && add_lang "$RED" "" "$(rustc --version | awk '{print $2}')"
[ -f "$cwd/mix.exs" ] && command -v elixir >/dev/null 2>&1 && add_lang "$MAGENTA" "" "$(elixir --version 2>/dev/null | awk '/Elixir/{print $2}')"
{ [ -f "$cwd/pyproject.toml" ] || [ -f "$cwd/requirements.txt" ] || ls "$cwd"/*.py >/dev/null 2>&1; } && command -v python3 >/dev/null 2>&1 && add_lang "$CYAN" "" "$(python3 --version | awk '{print $2}')"
{ [ -f "$cwd/stack.yaml" ] || ls "$cwd"/*.hs >/dev/null 2>&1 || ls "$cwd"/*.cabal >/dev/null 2>&1; } && command -v ghc >/dev/null 2>&1 && add_lang "$MAGENTA" "" "$(ghc --version | awk '{print $NF}')"
{ [ -f "$cwd/pom.xml" ] || [ -f "$cwd/build.gradle" ] || [ -f "$cwd/build.gradle.kts" ]; } && command -v java >/dev/null 2>&1 && add_lang "$RED" "" "$(java --version 2>&1 | head -n1 | awk '{print $2}')"
[ -f "$cwd/Gemfile" ] && command -v ruby >/dev/null 2>&1 && add_lang "$RED" "" "$(ruby --version | awk '{print $2}')"
{ [ -f "$cwd/deno.json" ] || [ -f "$cwd/deno.jsonc" ]; } && command -v deno >/dev/null 2>&1 && add_lang "$CYAN" "🦕" "$(deno --version 2>/dev/null | awk 'NR==1{print $2}')"
{ ls "$cwd"/*.kt >/dev/null 2>&1 || ls "$cwd"/*.kts >/dev/null 2>&1; } && command -v kotlin >/dev/null 2>&1 && add_lang "$MAGENTA" "" "$(kotlin -version 2>&1 | awk '{print $3}')"
[ -f "$cwd/go.mod" ] && command -v go >/dev/null 2>&1 && add_lang "$CYAN" "" "$(go version | awk '{print $3}')"

# --- shared bar renderer: 10 cells, eighth-block resolution; result in $BAR ---
render_bar() {
  local p="$1" w=10 eighths full rem i parts=("" "▏" "▎" "▍" "▌" "▋" "▊" "▉")
  [ "$p" -gt 100 ] && p=100; [ "$p" -lt 0 ] && p=0
  eighths=$(( p * w * 8 / 100 ))
  full=$(( eighths / 8 )); rem=$(( eighths % 8 ))
  BAR=""
  for ((i = 0; i < full; i++)); do BAR+="█"; done
  if [ "$rem" -gt 0 ]; then BAR+="${parts[$rem]}"; full=$(( full + 1 )); fi
  for ((i = full; i < w; i++)); do BAR+="░"; done
}

# --- context window segment (usage bar + used/left percentages) ---
ctx_segment=""
if [ -n "$ctx_used" ]; then
  used_int=$(printf '%.0f' "$ctx_used")
  remaining_int=$(printf '%.0f' "${ctx_remaining:-0}")

  render_bar "$used_int"
  bar="$BAR"

  if [ "$remaining_int" -ge 50 ]; then
    ctx_color="$GREEN"
  elif [ "$remaining_int" -ge 20 ]; then
    ctx_color="$YELLOW"
  else
    ctx_color="$RED"
  fi

  ctx_segment=$(printf " ${ctx_color}ctx %s %s%%${RESET}${GRAY} (%s%% left)${RESET}" "$bar" "$used_int" "$remaining_int")
fi

# --- time segment ---
time_now=$(date +%R)

# --- rate-limit bars (5-hour session + 7-day weekly; each skipped if absent from stdin) ---
make_bar() {
  # make_bar <label> <used_pct> <resets_at_epoch> <reset_fmt>
  local label="$1" pct="$2" reset="$3" fmt="$4" window="$5" p b color rs=""
  p=$(printf '%.0f' "$pct")
  render_bar "$p"; b="$BAR"
  if [ "$p" -lt 50 ]; then color="$GREEN"; elif [ "$p" -lt 80 ]; then color="$YELLOW"; else color="$RED"; fi
  if [ -n "$reset" ]; then
    rs=$(date -r "$reset" +"$fmt" 2>/dev/null || date -d "@$reset" +"$fmt" 2>/dev/null)
    [ -n "$rs" ] && rs=$(printf "${GRAY} ↻%s${RESET}" "$rs")
  fi
  printf "${color}%s %s %s%%${RESET}%s" "$label" "$b" "$p" "$rs"

  # pace warning: projected time to hit 100% at the current burn rate, if before the reset
  case "$reset" in ''|*[!0-9]*) return ;; esac
  local now elapsed proj out
  now=$(date +%s)
  elapsed=$(( window - (reset - now) ))
  if [ "$elapsed" -gt 300 ] && [ "$elapsed" -le "$window" ] && [ "$p" -gt 0 ] && [ "$p" -lt 100 ]; then
    proj=$(( now + (100 - p) * elapsed / p ))
    if [ "$proj" -lt "$reset" ]; then
      out=$(date -r "$proj" +"$fmt" 2>/dev/null || date -d "@$proj" +"$fmt" 2>/dev/null)
      [ -n "$out" ] && printf "${RED} ⚠ out ~%s${RESET}" "$out"
    fi
  fi
}

limits_segment=""
[ -n "$five_pct" ] && limits_segment="${limits_segment} $(make_bar "5h" "$five_pct" "$five_reset" "%H:%M" 18000)"
[ -n "$week_pct" ] && limits_segment="${limits_segment} $(make_bar "7d" "$week_pct" "$week_reset" "%a %H:%M" 604800)"

# --- cost, duration, lines changed (line 2 left) ---
cost_seg=""; dur_seg=""; lines_seg=""
[ -n "$cost_usd" ] && cost_seg=$(printf "${YELLOW}\$%.2f${RESET}" "$cost_usd")
case "$dur_ms" in
  ''|*[!0-9]*) ;;
  *)
    mins=$(( dur_ms / 60000 ))
    if [ "$mins" -ge 60 ]; then dur_txt=$(printf '%dh%02dm' $(( mins / 60 )) $(( mins % 60 ))); else dur_txt="${mins}m"; fi
    dur_seg=$(printf "${GRAY}%s${RESET}" "$dur_txt") ;;
esac
la="${lines_added:-0}"; lr="${lines_removed:-0}"
case "$la" in *[!0-9]*) la=0 ;; esac
case "$lr" in *[!0-9]*) lr=0 ;; esac
if [ "$la" -gt 0 ] || [ "$lr" -gt 0 ]; then
  lines_seg=$(printf "${GREEN}+%s${RESET} ${RED}−%s${RESET}" "$la" "$lr")
fi

# --- plan + account (right side): local ~/.claude.json only, no network ---
org_plan=""
tier_plan=""
account=""
if [ -f "$HOME/.claude.json" ]; then
  acct_raw=$(jq -r '[
      (.oauthAccount.organizationType // ""),
      (.oauthAccount.userRateLimitTier // ""),
      (.oauthAccount.emailAddress // .oauthAccount.displayName // "")
    ] | @tsv' "$HOME/.claude.json" 2>/dev/null)
  org_raw=$(echo "$acct_raw" | cut -f1)
  tier_raw=$(echo "$acct_raw" | cut -f2)
  account=$(echo "$acct_raw" | cut -f3)
  case "$org_raw" in
    *team*)       org_plan="Team" ;;
    *enterprise*) org_plan="Enterprise" ;;
    *max*)        org_plan="Max" ;;
    *pro*)        org_plan="Pro" ;;
    "")           org_plan="" ;;
    *)            org_plan=$(echo "$org_raw" | sed 's/^claude_//' | awk '{print toupper(substr($0,1,1)) substr($0,2)}') ;;
  esac
  case "$tier_raw" in
    *max_20x*) tier_plan="Max 20x" ;;
    *max_5x*)  tier_plan="Max 5x" ;;
    *max*)     tier_plan="Max" ;;
    *pro*)     tier_plan="Pro" ;;
    *)         tier_plan="" ;;
  esac
  # skip duplicates (e.g. org "Max" + tier "Max 5x")
  [ "$org_plan" = "Max" ] && [ -n "$tier_plan" ] && org_plan=""
  [ "$org_plan" = "$tier_plan" ] && tier_plan=""
fi

# --- assemble: line 1 = prompt + time | plan · tier · account; line 2 = ctx bar | 5h + 7d bars ---
# Code Mode badge: the status line inherits the session's env, so this is the running session's mode
code_mode_seg=""
[ "${CLAUDE_CODE_EXPERIMENTAL_CODE_MODE:-}" = "1" ] && code_mode_seg=$(printf " ${MAGENTA}󰅩 code mode${RESET}")

left=$(printf "${GRAY}%s${RESET} ${BLUE} %s${RESET}%s%s ${MAGENTA}[%s]${RESET}%s ${GRAY} %s${RESET}" \
  "$os_icon" "$dir_display" "$git_segment" "$lang_segment" "$model" "$code_mode_seg" "$time_now")

sep=$(printf "${GRAY} · ${RESET}")
right=""
add_right() { if [ -n "$right" ]; then right="${right}${sep}$1"; else right="$1"; fi; }
[ -n "$org_plan" ] && add_right "$(printf "${YELLOW}%s${RESET}" "$org_plan")"
[ -n "$tier_plan" ] && add_right "$(printf "${YELLOW}%s${RESET}" "$tier_plan")"
[ -n "$account" ] && add_right "$(printf "${CYAN}%s${RESET}" "$account")"

# terminal width: COLUMNS, else tty, else 120
cols="${COLUMNS:-}"
[ -z "$cols" ] && cols=$( { stty size </dev/tty; } 2>/dev/null | awk '{print $2}')
[ -z "$cols" ] && cols=$(tput cols 2>/dev/null)
case "$cols" in ''|*[!0-9]*) cols=120 ;; esac

strip_ansi() { sed -E $'s/\x1b\\[[0-9;]*m//g'; }
export LC_ALL="${LC_ALL:-en_US.UTF-8}"
# slack in emit_row: 4 for the host's side padding, +2 for possible double-width icon glyphs
emit_row() {
  # emit_row <left> <right>: right-align <right>; stack on two lines if too narrow
  local l="$1" r="$2" lw rw p
  lw=$(printf '%s' "$l" | strip_ansi | wc -m | tr -d ' ')
  rw=$(printf '%s' "$r" | strip_ansi | wc -m | tr -d ' ')
  p=$(( cols - lw - rw - 6 ))
  if [ -z "$r" ]; then
    [ -n "$l" ] && printf "%s\n" "$l"
  elif [ -z "$l" ]; then
    printf "%*s%s\n" "$(( cols - rw - 4 > 0 ? cols - rw - 4 : 0 ))" "" "$r"
  elif [ "$p" -ge 2 ]; then
    printf "%s%*s%s\n" "$l" "$p" "" "$r"
  else
    printf "%s\n%s\n" "$l" "$r"
  fi
}

# line 2 left: ctx bar, cost, duration, lines changed (each only if present)
line2_left="${ctx_segment# }"
l2_add() { if [ -n "$line2_left" ]; then line2_left="${line2_left} $1"; else line2_left="$1"; fi; }
[ -n "$cost_seg" ] && l2_add "$cost_seg"
[ -n "$dur_seg" ] && l2_add "$dur_seg"
[ -n "$lines_seg" ] && l2_add "$lines_seg"

# line 2 right: 5h / 7d bars (limits_segment has a leading space per bar)
limits_right="${limits_segment# }"

emit_row "$left" "$right"
[ -n "$line2_left$limits_right" ] && emit_row "$line2_left" "$limits_right"
