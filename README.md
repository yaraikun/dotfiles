<div align="center">
  <h1 align="center">Dotfiles..?</h1>
  <p>Personal configuration files managed with GNU Stow.</p>

<a href="https://www.gnu.org/software/stow/"><img src="https://img.shields.io/badge/GNU_Stow-Symlinks-A42E2B?style=flat-square&logo=gnu&logoColor=white" alt="GNU Stow" /></a>
<a href="https://neovim.io/"><img src="https://img.shields.io/badge/Neovim-Editor-57A143?style=flat-square&logo=neovim&logoColor=white" alt="Neovim" /></a>
<a href="https://github.com/tmux/tmux"><img src="https://img.shields.io/badge/tmux-Multiplexer-1BB91F?style=flat-square&logo=tmux&logoColor=white" alt="tmux" /></a>
<a href="https://wezfurlong.org/wezterm/"><img src="https://img.shields.io/badge/WezTerm-Terminal-4E49EE?style=flat-square&logo=wezterm&logoColor=white" alt="WezTerm" /></a>
<a href="https://www.zsh.org/"><img src="https://img.shields.io/badge/Zsh-Shell-F15A24?style=flat-square&logo=zsh&logoColor=white" alt="Zsh" /></a>
<a href="https://git-scm.com/"><img src="https://img.shields.io/badge/Git-VCS-F05032?style=flat-square&logo=git&logoColor=white" alt="Git" /></a>

</div>

---

###### Setup as of 12-14-26 (did a whole nvim.conf rewrite during the break)

---

This repository holds my personal configuration files. This README is mainly for my use in case I forget my own setup. If you see any passwords... Cooked.

> **Reminder to self:** For the love of everything that is good, update `stow` if you add anything. You don't want to spend an hour figuring simple ahh dotfiles out.

## Packages

Each top-level directory mirrors `$HOME` and links into place with GNU Stow.

| Package    | Target Path                 | Description                                                |
| :--------- | :-------------------------- | :--------------------------------------------------------- |
| `git`      | `~/.gitconfig`              | Git aliases, defaults, and `.global-gitignore`             |
| `mpv`      | `~/.config/mpv/`            | Video playback, shaders, subtitles, and keybinds           |
| `nvim`     | `~/.config/nvim/`           | Neovim config (`vim.pack`, LSP, Treesitter, Rose Pine)     |
| `opencode` | `~/.config/opencode/`       | OpenCode configuration and custom skills                   |
| `scripts`  | `~/.local/scripts/`         | Custom shell scripts (`tmux-sessionizer`, `puller`, etc.)  |
| `tmux`     | `~/.tmux.conf`              | Prefix `C-a`, vim pane navigation, and sessionizer binds   |
| `wezterm`  | `~/.wezterm.lua`            | Rose Pine theme, Fira Code font, and window settings       |
| `zsh`      | `~/.zshrc`                  | Oh My Zsh, aliases, `fzf`, `eza`, `bat`, and PATH exports  |

## Quick Setup

### 1. Prerequisites

Install GNU Stow and the target applications you plan to use.

```bash
# macOS
brew install stow

# Debian / Ubuntu
sudo apt install stow
```

### 2. Installation

```bash
git clone [https://github.com/yaraikun/dotfiles.git](https://github.com/yaraikun/dotfiles.git) ~/.dotfiles
cd ~/.dotfiles
chmod +x STOW
./STOW
```

## Commands Cheat Sheet

The `.stowrc` file sets the default target to `~` and enables restow (`-R`) and verbose output (`-v`).

| Command                                | Description                                              |
| :------------------------------------- | :------------------------------------------------------- |
| `./STOW   `                            | Link all packages into `$HOME`                           |
| `stow <package>`                       | Link or restow a single package (for example, `stow nvim`) |
| `stow -n <package>`                    | Preview symlink changes without modifying files          |
| `stow -D <package>`                    | Remove symlinks for a single package                     |
| `stow --adopt <package> && git checkout -- .` | Overwrite existing conflicting files with repo versions |
