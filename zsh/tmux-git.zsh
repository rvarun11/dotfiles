# Auto-split tmux + open nvim (:0G) | claude when entering a git repo, and keep
# the window/pane names tracking whichever worktree/branch is current.
autoload -Uz add-zsh-hook

_tmux_git_split() {
  # Skip non-interactive shells — e.g. Claude Code snapshots this and runs `cd`
  # in a non-interactive shell, which would inject keystrokes into the pane.
  [[ -o interactive ]] || return
  (( ZSH_SUBSHELL == 0 )) || return                           # not from a subshell — its `cd` is ephemeral
  [[ -n "$TMUX" ]] || return                                  # only inside tmux
  git rev-parse --is-inside-work-tree &>/dev/null || return   # only in a git work tree
  [[ "$(tmux display-message -p '#{window_panes}')" == 1 ]] || return  # only if single pane

  # With linked worktrees, only split inside a worktree — not the main tree
  # (nor its subdirs, e.g. the .claude/worktrees/ folder that holds them).
  # (wc runs first so the common no-worktree case skips the rev-parse calls.)
  # Canonicalize both dirs (:A = realpath): git prints --git-dir absolute but
  # --git-common-dir relative from a subdir, so a raw == only matched at the
  # main tree's top and split on every other main-tree folder.
  if [[ "$(git worktree list | wc -l)" -gt 1 ]]; then
    local gitdir commondir
    gitdir=$(git rev-parse --git-dir);           gitdir=${gitdir:A}
    commondir=$(git rev-parse --git-common-dir); commondir=${commondir:A}
    [[ "$gitdir" == "$commondir" ]] && return   # in the main tree → don't split
  fi

  local left new
  left=$(tmux display-message -p '#{pane_id}')
  new=$(tmux split-window -h -l 50% -P -F '#{pane_id}')   # -P -F prints the new pane id
  tmux send-keys -t "$left" "nvim -c '0G'" C-m           # left  = editor (fugitive :0G status)
  tmux send-keys -t "$new"  'claude' C-m                 # right = claude (keeps focus)
}
add-zsh-hook chpwd _tmux_git_split

# Keep the window/pane names tracking the current workspace. Runs on every cd
# (worktree switches) *and* every prompt (branch switches, which never fire
# chpwd) — the split above only names things once, so without this the names
# stay pinned to whichever repo happened to open the window.
_TMUX_WS_LAST=''
_tmux_ws_title() {
  [[ -o interactive ]] || return
  (( ZSH_SUBSHELL == 0 )) || return
  [[ -n "$TMUX" ]] || return

  # Label = branch name, else the directory name.
  local base
  base=$(git branch --show-current 2>/dev/null)
  if [[ -z "$base" ]]; then
    git rev-parse --is-inside-work-tree &>/dev/null || return  # not a repo -> leave names alone
    base=${PWD:t}                                              # detached HEAD -> dir name
  fi

  # Cheap early-out: nothing moved since the last prompt, so skip the tmux forks.
  [[ "$PWD:$base" == "$_TMUX_WS_LAST" ]] && return
  _TMUX_WS_LAST="$PWD:$base"

  local cur curname
  cur=$(tmux display-message -p '#{window_id}:#W')
  curname=${cur#*:}; cur=${cur%%:*}

  # Already labelled for this workspace (base, or a de-duped base-N) -> done.
  # Without this the rename below would drop the -N suffix and the name would
  # flip-flop between base and base-1 on every prompt.
  [[ "$curname" == "$base" || "$curname" == "$base"-<-> ]] && return

  # De-dupe against the *other* windows only -> base-1, base-2…
  local name wins n=1
  name=$base
  wins=$(tmux list-windows -F '#{window_id} #W' |
         awk -v c="$cur" '$1 != c { print substr($0, index($0, " ") + 1) }')
  while grep -qxF -- "$name" <<< "$wins"; do name="$base-$n"; ((n++)); done
  tmux rename-window "$name"

  # Title every pane with the window name, so the nvim/claude panes match too
  # (dedup already happened at the window level; the panes inherit it).
  local p
  for p in ${(f)"$(tmux list-panes -F '#{pane_id}')"}; do
    tmux select-pane -t "$p" -T "$name"   # -T only sets the title, it does not focus
  done
}
add-zsh-hook chpwd  _tmux_ws_title   # after _tmux_git_split, so a fresh split gets named
add-zsh-hook precmd _tmux_ws_title
