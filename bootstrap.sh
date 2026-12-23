#!/usr/bin/env bash
# Set a machine up from this repo. Safe to rerun: every step skips what is
# already done, and nothing here overwrites an existing file.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo"

packages=(zsh tmux ghostty git gh)
tpm_dir="$HOME/.tmux/plugins/tpm"
nvim_repo="https://github.com/rvarun11/kickstart-modular.nvim.git"
nvim_dir="$HOME/Git/kickstart-modular.nvim"

step() { printf '\n==> %s\n' "$1"; }

# ---- Homebrew ----
if ! command -v brew >/dev/null 2>&1; then
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  else
    echo "Homebrew is not installed. Install it from https://brew.sh, then rerun." >&2
    exit 1
  fi
fi

step "Installing packages from Brewfile"
# --no-upgrade: a rerun installs what is missing and leaves the rest alone.
brew bundle --no-upgrade --file "$repo/Brewfile"

# ---- Symlinks ----
step "Linking packages: ${packages[*]}"
# Flags come from .stowrc (--target=~, --no-folding). Stow refuses to replace a
# real file: move that file into the matching package, then rerun.
stow --verbose "${packages[@]}"

# ---- Claude Code ----
# A starting point for a new machine only. Never linked, never overwritten: the
# live file holds machine- and project-specific entries that stay out of this repo.
if [[ ! -e "$HOME/.claude/settings.json" ]]; then
  step "Seeding ~/.claude/settings.json from the example"
  mkdir -p "$HOME/.claude"
  cp "$repo/claude/settings.example.json" "$HOME/.claude/settings.json"
fi

# ---- tmux plugins ----
if [[ ! -d "$tpm_dir" ]]; then
  step "Cloning tpm"
  git clone https://github.com/tmux-plugins/tpm "$tpm_dir"
fi

step "Installing tmux plugins"
# TPM asks the tmux server where plugins live, so one has to be running with
# the config loaded. Start a throwaway session if there is none.
started_session=""
if ! tmux has-session 2>/dev/null; then
  tmux new-session -d -s dotfiles-bootstrap
  started_session=1
fi
tmux set-environment -g TMUX_PLUGIN_MANAGER_PATH "$HOME/.tmux/plugins/"
"$tpm_dir/bin/install_plugins"
if [[ -n "$started_session" ]]; then
  tmux kill-session -t dotfiles-bootstrap
fi

# ---- Neovim ----
if [[ ! -d "$nvim_dir" ]]; then
  step "Cloning the Neovim config"
  mkdir -p "$(dirname "$nvim_dir")"
  git clone "$nvim_repo" "$nvim_dir"
fi
if [[ -L "$HOME/.config/nvim" ]]; then
  : # already linked
elif [[ -e "$HOME/.config/nvim" ]]; then
  echo "~/.config/nvim exists and is not a symlink; leaving it alone." >&2
else
  step "Linking ~/.config/nvim"
  mkdir -p "$HOME/.config"
  ln -s "$nvim_dir" "$HOME/.config/nvim"
fi

cat <<'EOF'

Done. Still manual on a new machine:
  - ~/.zprofile        machine-local; Homebrew's installer tells you what to add
  - ~/.zsh_secrets     API keys; sourced by zsh if it exists
  - devenv             nix profile install nixpkgs#devenv
  - Claude Code        caveman-blocks hooks install; /auto-mode-setup
  - First nvim start   installs plugins from nvim-pack-lock.json
EOF
