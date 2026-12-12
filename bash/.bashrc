#!/usr/bin/env bash

# If not running interactively, don't do anything
[[ $- == *i* ]] || return

export LC_COLLATE=C

# Shell History
HISTSIZE=10000
HISTFILESIZE=20000
shopt -s histappend
export HISTCONTROL=ignoreboth:erasedups

# Prepend directories to PATH without duplicates
prepend_path() {
    [[ -d "$1" ]] || return
    case ":$PATH:" in
    *":$1:"*) ;;
    *) PATH="$1:$PATH" ;;
    esac
}

prepend_path "$HOME/.dotfiles/scripts"
prepend_path "$HOME/.dotfiles/bin"
export PATH

# Aliases and functions (loaded after PATH is configured)
if [[ -f "$HOME/.dotfiles/bash/.bash-aliases" ]]; then
    # shellcheck disable=SC1091
    . "$HOME/.dotfiles/bash/.bash-aliases"
fi
if [[ -f "$HOME/.dotfiles/bash/.bash-functions" ]]; then
    # shellcheck disable=SC1091
    . "$HOME/.dotfiles/bash/.bash-functions"
fi

# Readline history search bindings
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'

parse_git_branch() {
    local git_info toplevel relpath branch repo_name localpath state symbol

    # Single call to verify work tree and resolve repo root + relative prefix
    git_info=$(git rev-parse --show-toplevel --show-prefix 2>/dev/null) || return
    toplevel=${git_info%%$'\n'*}
    relpath=${git_info#*$'\n'}
    [[ "$relpath" == "$toplevel" ]] && relpath=""

    repo_name=$(basename "$toplevel")
    if [[ -z "$relpath" ]]; then
        localpath="${repo_name}/"
    else
        localpath="${repo_name}/${relpath}"
    fi

    branch=$(git symbolic-ref --short HEAD 2>/dev/null || git rev-parse --short HEAD 2>/dev/null)

    # Check tracked, staged, and untracked changes in one call
    if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
        state="dirty"
        symbol="✗"
    elif git rev-parse --abbrev-ref --symbolic-full-name "@{u}" >/dev/null 2>&1 &&
        [[ "$(git rev-list --count "@{u}"..HEAD 2>/dev/null)" -gt 0 ]]; then
        state="unpushed"
        symbol="↑"
    else
        state="clean"
        symbol="✓"
    fi

    printf '%s|%s|%s|%s\n' "$branch" "$localpath" "$state" "$symbol"
}

build_prompt() {
    local info color branch prefix state symbol

    info=$(parse_git_branch)

    # Base configuration: user@hostname:cwd
    PS1='\[\033[0;32m\]\u@\h\[\033[0m\]:\[\033[0;34m\]\W\[\033[0m\]'

    if [[ -n "$info" ]]; then
        IFS="|" read -r branch prefix state symbol <<<"$info"
        case "$state" in
        dirty) color='\[\033[0;31m\]' ;;    # Red
        unpushed) color='\[\033[0;33m\]' ;; # Yellow
        *) color='\[\033[0;32m\]' ;;        # Green
        esac
        PS1+=" ${color}(${branch} ${symbol} | ${prefix})\[\033[0m\]"
    fi

    # Indicate command line context execution terminal ($ or # for root)
    PS1+=' \$ '
}

prompt_hook() {
    history -a
    build_prompt
}

if [[ ";${PROMPT_COMMAND:-};" != *";prompt_hook;"* ]]; then
    PROMPT_COMMAND="prompt_hook${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi

if [[ ${SHLVL:-1} -eq 1 ]] && command -v fastfetch &>/dev/null; then
    fastfetch
fi
