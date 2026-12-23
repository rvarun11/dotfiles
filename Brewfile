# What the configs in this repo need, and nothing else.
# Install with `brew bundle` (bootstrap.sh does this).

# Shell
brew "direnv"                   # hooked in .zshrc
brew "eza"                      # aliased to ls
brew "fzf"                      # worktree and directory pickers
brew "powerlevel10k"            # prompt theme, sourced by .zshrc
brew "zoxide"
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"

# Terminal and editor
brew "tmux"
brew "neovim"
brew "ripgrep"                  # Telescope's finder and live grep
brew "tree-sitter-cli"          # nvim-treesitter builds parsers with it
# node@22 is keg-only, and `brew bundle` unlinks a keg-only formula unless told
# otherwise, which takes `node` off PATH and breaks Mason's JS language servers.
brew "node@22", link: true

# Git
brew "gh"
brew "git-lfs"                  # .gitconfig marks the LFS filter as required

# Dotfiles
brew "stow"

cask "ghostty"
