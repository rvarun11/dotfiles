# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Keep $PATH free of duplicates. .zshrc runs for *every* interactive shell, so
# the unconditional prepends below compound each time one is nested inside
# another (a plain `zsh`, a tmux pane, a tool that snapshots the env) — three
# levels deep meant three copies of ~/.local/bin. -U dedupes on assignment and
# keeps the leftmost entry, so prepending still wins precedence.
typeset -U path PATH

# Homebrew env (PATH, FPATH, MANPATH). ~/.zprofile runs this too for login
# shells, but that file is machine-local and untracked, and everything below
# needs brew's bin dir, so don't depend on it. The -U above keeps the repeat
# from duplicating PATH entries.
[[ -x /opt/homebrew/bin/brew ]] && eval "$(/opt/homebrew/bin/brew shellenv)"

eval "$(direnv hook zsh)"

source /opt/homebrew/share/powerlevel10k/powerlevel10k.zsh-theme

# Enable vi. Stays here rather than in a part file: it resets the keymap, so it
# has to run before history.zsh installs the arrow-key bindings.
bindkey -v

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# ---- Modular config ----
# %x is the file currently being sourced, and :A resolves the ~/.zshrc symlink
# back into the dotfiles repo — so this finds the parts in .config/zsh/ beside
# it wherever the repo is cloned, from any cwd. ($0 does NOT work here: in an rc
# file it is just "zsh", so ${0:A:h} would silently expand to the current
# directory instead.) Stow links the same files into ~/.config/zsh, but going
# through the repo means a new part loads before the next `stow` run.
#
# The list is explicit rather than a *.zsh glob because load order matters
# and alphabetical order is not the right one: history.zsh must follow the
# `bindkey -v` above, and tools.zsh registers zoxide's chpwd hook, which should
# precede the tmux hooks in tmux-git.zsh.
ZSH_PARTS=${${(%):-%x}:A:h}/.config/zsh
for _part in history tools tmux-git worktree; do
  source $ZSH_PARTS/$_part.zsh
done
unset _part
