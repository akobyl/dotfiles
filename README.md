# dotfiles

My shell, editor and terminal config, managed with [chezmoi](https://www.chezmoi.io/).
One set of files is shared by Linux, macOS and Windows (through WSL).

## What's here

| Source | Installs to | What it sets up |
| --- | --- | --- |
| `dot_zshrc` | `~/.zshrc` | PATH, aliases, and hooks for atuin, starship, zoxide, nvm and fzf |
| `dot_config/starship.toml` | `~/.config/starship.toml` | Minimal prompt: directory, git, command duration, Python venv |
| `dot_config/nvim/` | `~/.config/nvim/` | [LazyVim](https://www.lazyvim.org/) with language extras, Copilot, toggleterm and the bamboo theme |
| `dot_config/wezterm/` | `~/.config/wezterm/` | Modular WezTerm config with theme, font, emoji and project pickers. [Keys and details](dot_config/wezterm/README.md) |
| `run_onchange_deploy-wezterm.sh.tmpl` | (script) | Copies the WezTerm config from WSL to Windows when it changes |

## Install

Install chezmoi, then:

```sh
chezmoi init akobyl/dotfiles
chezmoi diff     # check what will change
chezmoi apply
```

chezmoi only installs the config, not the programs. `.zshrc` expects zsh,
[atuin](https://atuin.sh/), [starship](https://starship.rs/) and
[zoxide](https://github.com/ajeetdsouza/zoxide); nvm and fzf are optional.
You'll also want Neovim, WezTerm and FiraCode Nerd Font. The WezTerm theme preview
needs `python3` and `fzf`.

## Platforms

**Linux** is the main setup, and everything here is written for it. The `tdm` dark/light
toggle needs GNOME, and `pbcopy`/`pbpaste` are aliases for `xclip`.

**macOS** uses the same files. WezTerm detects it and uses Cmd instead of Ctrl+Shift
for the main shortcuts. `.zshrc` isn't adapted yet:

- The `pbcopy`/`pbpaste` aliases replace the built-in commands, so remove them.
- `tdm` won't work.
- A few paths are hardcoded to `/home/andy`.

**Windows (WSL)** runs chezmoi inside WSL, with WezTerm installed on Windows:

- `chezmoi apply` also copies the WezTerm config to `C:\Users\Andy\.config\wezterm`
  if `/mnt/c` is mounted. That path is set in the deploy script.
- WezTerm opens straight into the `Ubuntu-22.04` distro as `andy`. Change this in
  `wezterm.lua` if yours is different.
- The theme picker is a plain list, without the live preview.

## Machine-specific settings

`~/.config/wezterm/local_config.lua` isn't tracked. It sets the status bar's weather
location (default: New York):

```lua
return { location = "your city or ZIP" }
```

## Updating

```sh
chezmoi re-add    # copy edits from live files back into this repo
chezmoi cd        # then commit and push
chezmoi update    # on other machines: pull and apply
```
