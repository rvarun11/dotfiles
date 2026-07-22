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
  [[ -n "$TMUX" ]] || return                                  # only inside tmux
  git rev-parse --is-inside-work-tree &>/dev/null || return   # only in a git work tree
  [[ "$(tmux display-message -p '#{window_panes}')" == 1 ]] || return  # only if single pane

  # With linked worktrees, only split inside a worktree — not the main tree.
  # (wc runs first so the common no-worktree case skips the rev-parse calls.)
  if [[ "$(git worktree list | wc -l)" -gt 1 \
        && "$(git rev-parse --git-dir)" == "$(git rev-parse --git-common-dir)" ]]; then
    return
  fi

  local left new
  left=$(tmux display-message -p '#{pane_id}')
  new=$(tmux split-window -h -l 50% -P -F '#{pane_id}')   # -P -F prints the new pane id
  tmux send-keys -t "$left" "nvim -c '0G'" C-m           # left  = editor (fugitive :0G status)
  tmux send-keys -t "$new"  'claude' C-m                 # right = claude (keeps focus)

  # Name the window after the branch (fallback: dir), de-duping -> name-1, name-2…
  local name wins n=1
  name=$(git branch --show-current 2>/dev/null); [[ -n "$name" ]] || name=${PWD:t}
  wins=$(tmux list-windows -F '#W')
  if grep -qxF -- "$name" <<< "$wins"; then
    while grep -qxF -- "$name-$n" <<< "$wins"; do ((n++)); done
    name+="-$n"
  fi
  tmux rename-window "$name"
}
add-zsh-hook chpwd _tmux_git_split

# gw [query] — fuzzy-cd into a git worktree. `gw` opens the picker; `gw foo`
# pre-filters and jumps straight there if the match is unique.
gw() {
  local line
  line=$(git worktree list 2>/dev/null | fzf --height 40% --reverse \
         --query="$1" --select-1 --exit-0) || return
  cd "${line%% *}"   # first column is the path
}

export PATH="$HOME/.local/bin:$PATH"

# Storyboarder worktree helper: sb up|down|cd  (scripts/sb.sh in the repo)
[ -f "$HOME/Git/storyboarder/scripts/sb.sh" ] && source "$HOME/Git/storyboarder/scripts/sb.sh"
