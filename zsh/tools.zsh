# ---- Editor ----
# Without these, anything that opens "your editor" (Claude Code's ctrl+g, git
# commit, crontab -e) falls back to macOS's /usr/bin/vi. Apple's build, when
# invoked as `vi`, exits 1 if any command failed during the session — a typo
# like `:Wq` is enough — even though a later `:wq` saved the file. Callers read
# that as "editor failed" and throw the text away.
export EDITOR=nvim
export VISUAL=nvim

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
