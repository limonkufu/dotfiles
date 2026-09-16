#!/usr/bin/env bash

# Claude Code status line script
# Mirrors the ~/.bash_prompt PS1 style (Solarized Dark theme)
# Reads JSON from stdin with session/model/context info

# Colors (Solarized, matching ~/.bash_prompt)
reset="\033[0m"
bold="\033[1m"
orange="\033[38;5;166m"
yellow="\033[38;5;136m"
green="\033[38;5;64m"
violet="\033[38;5;61m"
blue="\033[38;5;33m"
cyan="\033[38;5;37m"
white="\033[38;5;15m"

# Read JSON input from stdin
input=$(cat)

# Extract fields from JSON
CWD=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
MODEL=$(echo "$input" | jq -r '.model.display_name // empty')
REMAINING=$(echo "$input" | jq -r '.context_window.remaining_percentage // empty')

# Fallback to shell pwd if JSON cwd is empty
[ -z "$CWD" ] && CWD="$(pwd)"

# Git branch and status (using --no-optional-locks to avoid lock contention)
prompt_git() {
    git --no-optional-locks -C "$CWD" rev-parse --is-inside-work-tree &>/dev/null || return

    local branchName s=''
    branchName="$(git --no-optional-locks -C "$CWD" symbolic-ref --quiet --short HEAD 2>/dev/null || \
        git --no-optional-locks -C "$CWD" rev-parse --short HEAD 2>/dev/null || \
        echo '(unknown)')"

    ! git --no-optional-locks -C "$CWD" diff --quiet --ignore-submodules --cached 2>/dev/null && s+='+'
    ! git --no-optional-locks -C "$CWD" diff-files --quiet --ignore-submodules -- 2>/dev/null && s+='!'
    [ -n "$(git --no-optional-locks -C "$CWD" ls-files --others --exclude-standard 2>/dev/null)" ] && s+='?'
    git --no-optional-locks -C "$CWD" rev-parse --verify refs/stash &>/dev/null && s+='$'

    [ -n "${s}" ] && s=" [${s}]"
    printf "${white} on ${violet}%s${blue}%s" "${branchName}" "${s}"
}

# Line 1: user at host in cwd [on branch [status]]
printf "${bold}${orange}%s${reset}" "$(whoami)"
printf "${white} at "
printf "${yellow}%s${reset}" "$(hostname -s)"
printf "${white} in "
printf "${green}%s${reset}" "$CWD"
prompt_git

# Separator then model and context info
if [ -n "$MODEL" ]; then
    printf "${white} | ${cyan}%s${reset}" "$MODEL"
fi

if [ -n "$REMAINING" ]; then
    printf "${white} | ${yellow}ctx: %s%%${reset}" "$(printf '%.0f' "$REMAINING")"
fi
