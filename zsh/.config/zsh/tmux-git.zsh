# tmux workspace tooling: `sc` opens the nvim | claude split on demand, and
# _tmux_ws_title keeps window/pane names tracking the current worktree/branch.
# Plain `cd` only ever navigates.
autoload -Uz add-zsh-hook

# One-shot deferred launcher: runs a command right before the next prompt —
# i.e. after direnv has loaded the dir's env and _tmux_ws_title has named the
# panes. sc arms it in the invoking shell via _SC_CMD; new panes arm it via
# the SC_RUN env var (tmux split-window -e, see the bottom of this file).
# send-keys can't do this job: keystrokes sent while a fresh pane's shell is
# still initializing (cold direnv/devenv loads) get flushed before the line
# editor reads them — the command is echoed but never runs.
_sc_autorun() {
  add-zsh-hook -d precmd _sc_autorun
  local cmd=${SC_RUN:-$_SC_CMD}
  unset SC_RUN _SC_CMD
  # stdio explicitly on the pane's tty: p10k instant prompt points stdin at
  # /dev/null until the first prompt, and claude reads that as "non-interactive"
  # and dies asking for --print input.
  [[ -n $cmd ]] && eval "$cmd" <$TTY >$TTY 2>&1
}

# sc [dir|query] — cd, then split 50/50: nvim on fugitive status (left),
# claude (right, keeps focus). Naming is _tmux_ws_title's job. Refuses to
# split a window that already has panes.
#   sc src/api   real path -> plain cd
#   sc 1446      otherwise -> fzf over this repo's worktrees + all subdirs
#                (recursive), query pre-filled; a unique match jumps straight
#   sc . / sc    split in the current folder
sc() {
  [[ -n "$TMUX" ]] || { print -u2 'sc: not inside tmux'; return 1 }
  [[ "$(tmux display-message -p '#{window_panes}')" == 1 ]] ||
    { print -u2 'sc: tmux pane is already split'; return 1 }
  if (( $# )); then
    if [[ $# -gt 1 || $1 == -* || -d $1 ]]; then
      builtin cd "$@" || return
    else
      # Worktrees are listed explicitly: they live under hidden dirs
      # (.claude/worktrees/) that the find prune below skips.
      local target
      target=$( { git worktree list 2>/dev/null | awk '{print $1}'
                  find . -mindepth 1 \( -name '.*' -o -name node_modules \) -prune \
                       -o -type d -print 2>/dev/null } |
                fzf --height 40% --reverse --query="$1" --select-1 --exit-0)
      [[ -n "$target" ]] || return 1   # cancelled, or nothing matched
      builtin cd "$target" || return
    fi
  fi
  tmux split-window -h -l 50% -c "$PWD" -e SC_RUN=claude || return
  _SC_CMD="nvim -c '0G'"
  add-zsh-hook precmd _sc_autorun
}

# Keep the window/pane names tracking the current workspace. Runs on every cd
# (worktree switches) *and* every prompt (branch switches never fire chpwd).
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

  # Nothing moved since last prompt -> skip the tmux forks.
  [[ "$PWD:$base" == "$_TMUX_WS_LAST" ]] && return
  _TMUX_WS_LAST="$PWD:$base"

  local cur curname
  cur=$(tmux display-message -p '#{window_id}:#W')
  curname=${cur#*:}; cur=${cur%%:*}

  local name wins n=1
  if [[ "$curname" == "$base" || "$curname" == "$base"-<-> ]]; then
    # Window already labelled (base, or de-duped base-N): keep the exact name
    # so the -N suffix doesn't flip-flop. No early return — panes created
    # after the window was named (sc's claude pane) still need titling below.
    name=$curname
  else
    # De-dupe against the *other* windows only -> base-1, base-2…
    name=$base
    wins=$(tmux list-windows -F '#{window_id} #W' |
           awk -v c="$cur" '$1 != c { print substr($0, index($0, " ") + 1) }')
    while grep -qxF -- "$name" <<< "$wins"; do name="$base-$n"; ((n++)); done
    tmux rename-window "$name"
  fi

  # Title every pane with the window name. .tmux.conf sets allow-set-title
  # off, so programs (claude's status spinner, nvim) can't overwrite these.
  local p
  for p in ${(f)"$(tmux list-panes -F '#{pane_id}')"}; do
    tmux select-pane -t "$p" -T "$name"   # -T only sets the title, no focus
  done
}
add-zsh-hook chpwd  _tmux_ws_title
add-zsh-hook precmd _tmux_ws_title

# Panes spawned with SC_RUN in the environment (sc, the tmux `bind g` layout)
# run it once at the first prompt. Armed after the hooks above so it fires
# after direnv (hooked in .zshrc) and _tmux_ws_title have done their work.
if [[ -n $SC_RUN ]]; then
  add-zsh-hook precmd _sc_autorun
fi
