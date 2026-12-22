#!/usr/bin/env bash
# Running this inside a repo adds it to the list. ctrl-x in the list removes one.

s_list=${XDG_STATE_HOME:-$HOME/.local/state}/tmux-sessionizer/repos
mkdir -p "$(dirname "$s_list")"
touch "$s_list"

forget() {
    local rest
    rest=$(grep -vxF -- "$1" "$s_list")
    printf '%s' "${rest:+$rest$'\n'}" > "$s_list"
}

# latest first
remember() {
    forget "$1"
    local rest
    rest=$(< "$s_list")
    printf '%s\n' "$1" ${rest:+"$rest"} > "$s_list"
}

# a folder that is gone is hidden, not removed: its drive may just not be mounted
list() {
    while IFS= read -r s_dir; do
        [[ -d $s_dir ]] && echo "$s_dir"
    done < "$s_list"
}

case $1 in
    --forget) forget "$2"; exit ;;
    --list) list; exit ;;
esac

if [[ $# -eq 1 ]]; then
    s_path=$1
else
    s_repo=$(git rev-parse --show-toplevel 2> /dev/null) && remember "$s_repo"

    if [[ -z $(list) ]]; then
        echo "No repos yet"
        exit 0
    fi

    s_path=$(list | fzf --height 50% --reverse --header 'ctrl-x remove' \
        --bind "ctrl-x:execute-silent('$0' --forget {})+reload('$0' --list)")
    [[ -n $s_path ]] && remember "$s_path"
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

if ! tmux has-session -t "=$s_name" 2> /dev/null; then
    tmux new-session -ds "$s_name" -c "$s_path"
fi

if [[ -z $TMUX ]]; then
    tmux new-session -A -t "$s_name"
else
    tmux switch-client -t "$s_name"
fi
