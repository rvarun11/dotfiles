# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

eval "$(direnv hook zsh)"

ZSH_THEME="powerlevel10k/powerlevel10k"
source /opt/homebrew/share/powerlevel10k/powerlevel10k.zsh-theme

# Enable vi
bindkey -v

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

[ -f "/Users/varunrajput/.ghcup/env" ] && . "/Users/varunrajput/.ghcup/env" # ghcup-env

# history setup
HISTFILE=$HOME/.zhistory
SAVEHIST=1000
HISTSIZE=999
setopt share_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify

# completion using arrow keys (based on history)
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# ---- Eza (better ls) -----
alias ls="eza --icons=always"

# ---- Zoxide (better cd) ----
eval "$(zoxide init zsh)"

# -- zsh-secrets --
# It contains the API keys to different models
[ -f ~/.zsh_secrets ] && source ~/.zsh_secrets



# Auto-split tmux + open nvim (:0G) | claude when entering a git repo (interactive only)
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

  # Resolve this workspace's label: the branch name, else the directory name.
  local base
  base=$(git branch --show-current 2>/dev/null); [[ -n "$base" ]] || base=${PWD:t}

  # Name the window after it, de-duping against other windows -> base-1, base-2…
  local name wins n=1
  name=$base; wins=$(tmux list-windows -F '#W')
  while grep -qxF -- "$name" <<< "$wins"; do name="$base-$n"; ((n++)); done
  tmux rename-window "$name"

  # Title both panes with the window name, so the claude session matches the
  # window (dedup already happened at the window level; the panes inherit it).
  tmux select-pane -t "$left" -T "$name"
  tmux select-pane -t "$new"  -T "$name"
}
add-zsh-hook chpwd _tmux_git_split

# cd override: if the arg isn't a real path, fuzzy-match it against this repo's
# worktrees and cd there (e.g. `cd 1446` -> the pr-1446 worktree; unique match
# jumps straight, otherwise fzf opens pre-filtered). Everything else is a plain
# `cd`, so the chpwd split behaves exactly like a manual cd (no pane collapsing).
cd() {
  if [[ $# -ne 1 || $1 == -* || -d $1 ]]; then
    builtin cd "$@"; return
  fi
  local dir
  dir=$(git worktree list 2>/dev/null | fzf --height 40% --reverse \
        --query="$1" --select-1 --exit-0 | awk '{print $1}')
  builtin cd "${dir:-$1}"   # matched worktree, else fall back (errors like normal cd)
}

export PATH="$HOME/.local/bin:$PATH"
