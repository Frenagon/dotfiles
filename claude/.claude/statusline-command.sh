#!/usr/bin/env bash
# Claude Code status line, styled after this machine's Starship prompt
# (~/.dotfiles/starship/.config/starship.toml). There is no raw PS1 on this
# machine (the shell prompt is driven entirely by Starship), so this mirrors
# Starship's segments instead: directory, nix shell state, git branch/status,
# then Claude session info (model + context remaining).
#
# Colors are ANSI escapes chosen to echo Starship's defaults for each
# segment (bold cyan directory, bold blue nix, bold purple git branch,
# red/green git status). The status line is rendered dimmed by the terminal,
# so colors are kept rather than stripped.

input=$(cat)

cwd=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(printf '%s' "$input" | jq -r '.model.display_name // empty')
remaining=$(printf '%s' "$input" | jq -r '.context_window.remaining_percentage // empty')

RESET='\033[0m'
DIR_COLOR='\033[1;36m'
NIX_COLOR='\033[1;34m'
BRANCH_COLOR='\033[1;35m'
CLEAN_COLOR='\033[1;32m'
DIRTY_COLOR='\033[1;31m'
MODEL_COLOR='\033[2;37m'
SEP_COLOR='\033[2;37m'

# --- directory (mimic Starship's truncation_length = 2) ---
dir_display="$cwd"
if [ -n "$HOME" ] && [ "${cwd#"$HOME"}" != "$cwd" ]; then
  dir_display="~${cwd#"$HOME"}"
fi
IFS='/' read -ra __parts <<< "$dir_display"
__n=${#__parts[@]}
if [ "$__n" -gt 2 ]; then
  dir_display="${__parts[$((__n-2))]}/${__parts[$((__n-1))]}"
fi
[ -z "$dir_display" ] && dir_display="/"

out=$(printf "${DIR_COLOR}%s${RESET}" "$dir_display")

# --- nix shell state ---
if [ -n "$IN_NIX_SHELL" ]; then
  out="${out}$(printf " ${SEP_COLOR}via${RESET} ${NIX_COLOR} nix-shell(%s)${RESET}" "$IN_NIX_SHELL")"
fi

# --- git branch + status (skip optional locks; never touch the index) ---
if [ -n "$cwd" ] && git -C "$cwd" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks rev-parse --abbrev-ref HEAD 2>/dev/null)
  if [ -n "$branch" ]; then
    out="${out}$(printf " ${SEP_COLOR}on${RESET} ${BRANCH_COLOR} %s${RESET}" "$branch")"
    if [ -n "$(git -C "$cwd" --no-optional-locks status --porcelain 2>/dev/null)" ]; then
      out="${out}$(printf " ${DIRTY_COLOR}✗${RESET}")"
    else
      out="${out}$(printf " ${CLEAN_COLOR}✓${RESET}")"
    fi
  fi
fi

# --- Claude session info: model + context remaining ---
tail=""
[ -n "$model" ] && tail="$model"
if [ -n "$remaining" ]; then
  pct=$(printf '%.0f' "$remaining")
  [ -n "$tail" ] && tail="${tail} · "
  tail="${tail}${pct}% left"
fi
[ -n "$tail" ] && out="${out}$(printf " ${SEP_COLOR}|${RESET} ${MODEL_COLOR}%s${RESET}" "$tail")"

printf "%b" "$out"
