#!/usr/bin/env bash

echo "testing venv v0"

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

# Git status helper for prompt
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

    # Handle repositories with no commits yet (HEAD does not exist)
    if ! git rev-parse --verify HEAD >/dev/null 2>&1; then
        branch=$(git symbolic-ref --short HEAD 2>/dev/null || echo "unborn")
        state="empty"
        symbol="∅"
        printf '%s|%s|%s|%s\n' "$branch" "$localpath" "$state" "$symbol"
        return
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
get_python_venv() {
    if [[ -n "${VIRTUAL_ENV:-}" ]]; then
        basename "$VIRTUAL_ENV"
    elif [[ -n "${CONDA_DEFAULT_ENV:-}" && "${CONDA_DEFAULT_ENV}" != "base" ]]; then
        printf '%s' "$CONDA_DEFAULT_ENV"
    fi
}

build_prompt() {
    local info venv color branch prefix state symbol

    info=$(parse_git_branch)
    venv=$(get_python_venv)

    # Base configuration: user@hostname:cwd
    PS1='\[\033[0;32m\]\u@\h\[\033[0m\]:\[\033[0;34m\]\W\[\033[0m\]'

    if [[ -n "$venv" ]]; then
        PS1+=" \[\033[0;36m\](venv:${venv})\[\033[0m\]"
    fi

    if [[ -n "$info" ]]; then
        IFS="|" read -r branch prefix state symbol <<<"$info"
        case "$state" in
        dirty) color='\[\033[0;31m\]' ;;            # Red
        unpushed | empty) color='\[\033[0;33m\]' ;; # Yellow
        *) color='\[\033[0;32m\]' ;;                # Green (clean)
        esac
        PS1+=" ${color}(${branch} ${symbol} | ${prefix})\[\033[0m\]"
    fi

    # Indicate command line context execution terminal ($ or # for root)
    PS1+=' \$ '
}

auto_venv() {
    local dir="$PWD"
    local venv_path=""
    local activate_script=""

    while [[ "$dir" != "/" ]]; do
        if [[ -f "$dir/.venv/bin/activate" ]]; then
            venv_path="$dir/.venv"
            activate_script="$dir/.venv/bin/activate"
            break
        elif [[ -f "$dir/venv/bin/activate" ]]; then
            venv_path="$dir/venv"
            activate_script="$dir/venv/bin/activate"
            break
        fi
        dir=$(dirname "$dir")
    done

    if [[ -n "$venv_path" ]]; then
        # Already on this exact verified venv
        if [[ "${VIRTUAL_ENV:-}" == "$venv_path" && "${_AUTO_VENV_ACTIVE:-}" == "$venv_path" ]]; then
            return 0
        fi

        if [[ -r "$activate_script" ]] &&
            { [[ -x "$venv_path/bin/python3" ]] || [[ -x "$venv_path/bin/python" ]]; }; then
            # shellcheck source=/dev/null
            if source "$activate_script" 2>/dev/null && [[ "${VIRTUAL_ENV:-}" == "$venv_path" ]]; then
                _AUTO_VENV_ACTIVE="$venv_path"
            else
                unset _AUTO_VENV_ACTIVE
            fi
        else
            unset _AUTO_VENV_ACTIVE
        fi
    elif [[ -n "${_AUTO_VENV_ACTIVE:-}" ]]; then
        if [[ "${VIRTUAL_ENV:-}" == "$_AUTO_VENV_ACTIVE" ]] && declare -f deactivate >/dev/null 2>&1; then
            deactivate 2>/dev/null || true
        fi
        unset _AUTO_VENV_ACTIVE
    fi
}
prompt_hook() {
    history -a
    auto_venv
    build_prompt
}
if [[ ";${PROMPT_COMMAND:-};" != *";prompt_hook;"* ]]; then
    PROMPT_COMMAND="prompt_hook${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
fi

if [[ ${SHLVL:-1} -eq 1 ]] && command -v fastfetch &>/dev/null; then
    fastfetch
fi
