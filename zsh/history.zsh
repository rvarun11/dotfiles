# History
HISTFILE=$HOME/.zhistory
# HISTSIZE stays above SAVEHIST: hist_expire_dups_first needs the headroom to
# drop duplicates before it starts losing unique entries.
SAVEHIST=100000
HISTSIZE=110000
setopt share_history
setopt hist_expire_dups_first
setopt hist_ignore_dups
setopt hist_verify

# Arrow keys search history by the prefix already typed.
# Must load *after* the `bindkey -v` in .zshrc — switching to the vi keymap
# resets the bindings, so doing it the other way round silently drops these.
bindkey '^[[A' history-search-backward
bindkey '^[[B' history-search-forward

# ZLE plugins. Keep autosuggestions before syntax-highlighting: the highlighter
# wraps every ZLE widget that exists when it loads, so it goes after anything
# that adds widgets.
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
