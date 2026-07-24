# cd override: if the arg isn't a real path, fuzzy-match it against this repo's
# worktrees and cd there (e.g. `cd 1446` -> the pr-1446 worktree; unique match
# jumps straight, otherwise fzf opens pre-filtered). Everything else is a plain
# `cd`, so the chpwd hooks behave exactly like a manual cd (no pane collapsing).
cd() {
  if [[ $# -ne 1 || $1 == -* || -d $1 ]]; then
    builtin cd "$@"; return
  fi
  local dir
  dir=$(git worktree list 2>/dev/null | fzf --height 40% --reverse \
        --query="$1" --select-1 --exit-0 | awk '{print $1}')
  builtin cd "${dir:-$1}"   # matched worktree, else fall back (errors like normal cd)
}
