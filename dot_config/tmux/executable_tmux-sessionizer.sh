#!/usr/bin/env bash

if [[ $# -eq 1 ]]; then
    s_path=$1
else
    s_dirs=()
    [[ -d ~/Github ]] && s_dirs+=(~/Github)
    [[ -d ~/projects ]] && s_dirs+=(~/projects)
    [[ -d ~/repos ]] && s_dirs+=(~/repos)
    s_repo=$(git rev-parse --show-toplevel 2> /dev/null)

    # folders remembered on this machine, one per line
    s_saved=${XDG_STATE_HOME:-$HOME/.local/state}/tmux-sessionizer/dirs
    if [[ -f $s_saved ]]; then
        while IFS= read -r s_dir; do
            [[ -d $s_dir ]] && s_dirs+=("$s_dir")
        done < "$s_saved"
    fi

    # none: offer to remember the current folder, or the one holding the current repo
    if [[ ${#s_dirs[@]} -eq 0 ]]; then
        s_dir=$PWD
        [[ -n $s_repo ]] && s_dir=$(dirname "$s_repo")

        if [[ $s_dir == "$HOME" || $s_dir == / || -z $(find "$s_dir" -maxdepth 3 -name '.git' -print -quit 2> /dev/null) ]]; then
            echo "No project directories found"
            exit 0
        fi

        read -rn1 -p "Use ${s_dir/#"$HOME"/\~}? [y/N] " s_reply
        echo
        [[ $s_reply == [yY] ]] || exit 0

        mkdir -p "$(dirname "$s_saved")"
        echo "$s_dir" >> "$s_saved"
        s_dirs+=("$s_dir")
    fi

    # the current repo first, wherever it is; folders can overlap, so each repo once
    s_path=$({
        [[ -n $s_repo ]] && echo "$s_repo"
        find "${s_dirs[@]}" -maxdepth 3 -name '.git' | xargs -I{} dirname {}
    } | awk '!seen[$0]++' | fzf --height 50% --reverse)
fi

if [[ -z $s_path ]]; then
    exit 0
fi

s_name=$(basename "$s_path" | tr . _)
tmux_running=$(pgrep tmux)

if [[ -z $TMUX ]] && [[ -z $tmux_running ]]; then
    tmux new-session -s "$s_name" -c "$s_path"
    exit 0
fi

if ! tmux has-session -t "$s_name" 2> /dev/null; then
    tmux new-session -ds "$s_name" -c "$s_path"
fi

if [[ -z $TMUX ]]; then
    tmux new-session -A -t "$s_name"
else
    tmux switch-client -t "$s_name"
fi
