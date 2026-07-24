# ---- Eza (better ls) -----
alias ls="eza --icons=always"

# ---- Zoxide (better cd) ----
# Registers a chpwd hook to track visited dirs. Loading it here — before
# zsh/tmux-git.zsh — keeps that hook ahead of the tmux ones, so a `cd` is
# recorded whether or not the tmux hooks bail out.
eval "$(zoxide init zsh)"

# -- zsh-secrets --
# It contains the API keys to different models. Untracked and machine-local,
# so guard on existence rather than assuming a fresh checkout has it.
[ -f ~/.zsh_secrets ] && source ~/.zsh_secrets

# $path is tied to $PATH; the array form pairs with the `typeset -U path` in
# .zshrc, which makes this prepend idempotent no matter how deep the nesting.
path=($HOME/.local/bin $path)
