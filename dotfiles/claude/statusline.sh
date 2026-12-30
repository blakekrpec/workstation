#!/usr/bin/env bash
# Claude Code status line: model, current dir (~-shortened), git branch.
#
# Wired up by the statusLine key in dotfiles/claude/settings.managed.json and
# linked to ~/.claude/statusline.sh by roles/claude_settings. Claude Code pipes
# session JSON on stdin (model, workspace, session_id, cost, ...) and shows
# whatever this prints as the bottom line.
#
# Test without Claude Code:
#   echo '{"model":{"display_name":"Opus"},"workspace":{"current_dir":"'"$PWD"'"}}' \
#     | ~/.claude/statusline.sh

input=$(cat)

model=$(jq -r '.model.display_name // "?"' <<<"$input")
dir=$(jq -r '.workspace.current_dir // .cwd // empty' <<<"$input")
dir=${dir:-$PWD}
branch=$(git -C "$dir" branch --show-current 2>/dev/null)

# Bold magenta model, bold blue dir, bold green (branch) — branch only in a repo.
printf '\033[01;35m%s\033[00m \033[01;34m%s\033[00m' "$model" "${dir/#$HOME/\~}"
if [[ -n $branch ]]; then
    printf ' \033[01;32m(%s)\033[00m' "$branch"
fi
