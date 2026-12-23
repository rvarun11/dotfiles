# dotfiles

Shell, terminal and tool config for macOS on Apple silicon, linked into `$HOME`
with [GNU Stow](https://www.gnu.org/software/stow/).

## Setup

```sh
git clone https://github.com/rvarun11/dotfiles.git ~/Git/dotfiles
~/Git/dotfiles/bootstrap.sh
```

`bootstrap.sh` is safe to rerun. It:

1. installs the packages in `Brewfile` (without upgrading ones already there)
2. links the Stow packages into `~`
3. copies `claude/settings.example.json` to `~/.claude/settings.json` if there is none
4. clones TPM and installs the tmux plugins
5. clones the [Neovim config](https://github.com/rvarun11/kickstart-modular.nvim)
   and links `~/.config/nvim` to it

## Layout

Each top-level folder is a Stow package that mirrors `$HOME`.

| Package | Links into `~` |
|---|---|
| `zsh` | `.zshrc`, `.p10k.zsh`, `.config/zsh/*.zsh` |
| `tmux` | `.tmux.conf` |
| `ghostty` | `.config/ghostty/config` |
| `git` | `.gitconfig`, `.config/git/ignore` |
| `gh` | `.config/gh/config.yml` |

`claude/` is the exception. It is not a package and is never linked: it holds a
trimmed snapshot of the Claude Code settings, used only to seed a new machine.

## Changing things

- **Edit a file:** edit it here or through its link in `~`; they are the same file.
- **Add a file:** put it in a package at the path it should have under `~`, then
  run `stow <package>` from the repo root. Flags come from `.stowrc`.
- **A real file is in the way:** Stow refuses to overwrite it. Move it into the
  package, then run `stow` again.
- **Add a zsh part:** drop it in `zsh/.config/zsh/` and add its name to the list
  in `.zshrc`. Load order matters, so the list is explicit.

`.stowrc` sets `--no-folding` on purpose. Without it, on a machine where
`~/.config/gh` does not exist yet, Stow would link the whole folder and gh would
write its token file inside this repo.

## Not managed here

- `~/.zprofile`: machine-local. `.zshrc` loads Homebrew's environment itself.
- `~/.zsh_secrets`: API keys, sourced by `tools.zsh` when present.
- `~/.claude/settings.json`: the live file, which holds machine- and
  project-specific entries.
- `devenv`: installed with `nix profile install nixpkgs#devenv`.
