<div align="center">
  <a href="https://github.com/yaraikun">
    <img src="https://github.com/yaraikun.png" width="130" height="130" alt="yaraikun's avatar" style="border-radius: 50%;" />
  </a>

  <h1 align="center">eva.nvim</h1>
  <p>A modular, zero-plugin-manager Neovim configuration built on native <code>vim.pack</code>.</p>

  <a href="https://neovim.io/"><img src="https://img.shields.io/badge/Neovim-0.12%2B-57A143?style=flat-square&logo=neovim&logoColor=white" alt="Neovim" /></a>
  <a href="https://www.lua.org/"><img src="https://img.shields.io/badge/Lua-~3k_Lines-2C2D72?style=flat-square&logo=lua&logoColor=white" alt="Lua" /></a>
  <a href="https://neovim.io/doc/user/pack.html"><img src="https://img.shields.io/badge/Package_Manager-vim.pack-57A143?style=flat-square&logo=neovim&logoColor=white" alt="vim.pack" /></a>
  <a href="https://rosepinetheme.com/"><img src="https://img.shields.io/badge/Theme-Ros%C3%A9_Pine-EB6F92?style=flat-square" alt="Rosé Pine" /></a>
  <a href="#"><img src="https://img.shields.io/badge/Startup-30--60ms_(M1_Pro)-F6C177?style=flat-square" alt="Startup Time" /></a>
</div>

---

###### Rewrite as of 12-16-26 (~24 plugins, ~3k lines of Lua, 30–60ms startup / ~22.5MB RSS on a 16GB M1 Pro)

---

> **Note to self:** Add a new third-party plugin by returning a declarative spec in `lua/plugins/` (`event`, `ft`, `cmd`, `keys`, `opts`/`config`) handled by `lua/config/pack.lua`. Keep user-written modules in `lua/extensions/`—don't turn `lua/plugins/` back into an unorganized dumping ground.

## Table of Contents

- [Why this exists (the journey)](#why-this-exists-the-journey)
  - [Ditching `lazy.nvim` for `vim.pack`](#ditching-lazynvim-for-vimpack)
  - [Customizing `mini.pick`](#customizing-minipick)
  - [Cleaning up the directory structure](#cleaning-up-the-directory-structure)
  - [From `netrw` to Emacs Dired in `oil.nvim`](#from-netrw-to-emacs-dired-in-oilnvim)
  - [Chasing 30–60ms & building `pack.lua`](#chasing-3060ms--building-packlua)
  - [What I actually got out of it](#what-i-actually-got-out-of-it)
- [Architecture](#architecture)
- [What Makes This Setup Different](#what-makes-this-setup-different)
  - [1. Declarative Native Lazy-Loading (`lua/config/pack.lua`)](#1-declarative-native-lazy-loading-luaconfigpacklua)
  - [2. Emacs Dired Mode for `oil.nvim` (`lua/extensions/oil/dired.lua`)](#2-emacs-dired-mode-for-oilnvim-luaextensionsoildiredlua)
  - [3. Custom `mini.pick` Extensions (`lua/extensions/pick/`)](#3-custom-minipick-extensions-luaextensionspick)
  - [4. Built-in Startup Benchmarker (`lua/extensions/bench/bench.lua`)](#4-built-in-startup-benchmarker-luaextensionsbenchbenchlua)
- [Keymaps Cheat Sheet](#keymaps-cheat-sheet)
- [Roadmap / Next Up](#roadmap--next-up)

---

## Why this exists (the journey)

### Ditching `lazy.nvim` for `vim.pack`

This started as a simple port of my old `lazy.nvim` config (originally a copy-paste of ThePrimeagen's setup) so I could finally upgrade past 0.11—mostly pushed over the edge by native multicursors—and switch to built-in `vim.pack` (`packadd`).

### Customizing `mini.pick`

Being a Primeagen fan, the first things I wired up were my fuzzy finder and `harpoon2` since that's how I actually get around codebases. Instead of reaching for Telescope, I decided to finally try `mini.pick` after hearing about it for over a year. At first, I tried forcing a Telescope-style side-by-side preview onto it, which completely defeated the point of using a lightweight picker. Rather than adding bloat, I leaned into `mini.pick`'s built-in toggleable preview and built custom window scaling, key-interception, and preview-only modes around it.

### Cleaning up the directory structure

Once I wrote a second and third picker module (`preview.lua`, `harpoon.lua`, `health.lua`), I caught myself falling into the exact trap I hated in my old config and most configs out there: a flat `lua/plugins/` dumping ground with zero separation between plugin specs and actual custom logic. I restructured everything into `config/`, `plugins/` (third-party plugin specs), and `extensions/` (user-written modules) so custom code has a real home.

### From `netrw` to Emacs Dired in `oil.nvim`

From there, I tackled file navigation. I've always been a `netrw` defender—never saw the point of persistent file trees (even before watching Prime). File trees feel like clicky toys; `netrw` just gets out of the way when I need to create a file or directory without spinning up a tmux popup. Still, editing the filesystem like a text buffer with `oil.nvim` is hard to beat for mass refactors and renames. Because I missed Emacs `dired` (basically `netrw` on steroids) and couldn't find a solid port in Neovim, I built my own `dired` layer on top of `oil.nvim`—complete with permissions, human-readable file sizes, timestamps, free disk space in the winbar, and executable highlighting. Combined with native multicursors and Vim motions, manipulating files feels genuinely fun.

### Chasing 30–60ms & building `pack.lua`

When everything finally worked, startup sat around **120–180ms**. Naturally, I used "calculating milliseconds lost over a lifetime" as a productive excuse to procrastinate on actual projects (eventually turning that excuse into a built-in `:Bench` command). Optimizing files one by one brought it down to **70–100ms**, then **50–90ms**, until my plugin files turned into an unreadable mess of boilerplate autocmds. I extracted and standardized those patterns into `lua/config/pack.lua` so every plugin follows the exact same uniform loading contract, landing at **30–60ms** (~37.5ms avg, ~22.5MB RSS).

### What I actually got out of it

Looking back, I could have stayed on `lazy.nvim` and gotten similar numbers with almost zero effort—but doing it manually taught me how every layer actually talks to each other: package loading, Tree-sitter parsers, LSP, completions, diagnostics, formatting, and extending plugins from the inside out.

---

## Architecture

Everything is split cleanly between core editor configuration, declarative third-party plugin specs, and user-written extensions.

```text
nvim/
├── init.lua                      # Bootstraps lua/config
├── nvim-pack-lock.json           # Native vim.pack lockfile
├── lsp/
│   └── lua_ls.lua                # Native vim.lsp server overrides
└── lua/
    ├── config/
    │   ├── init.lua              # Enables vim.loader, loads core config & pack.setup("plugins")
    │   ├── options.lua           # Editor settings & disabled built-in legacy plugins
    │   ├── keymaps.lua           # Core motions, quickfix/loclist nav, native undotree
    │   ├── commands.lua          # Custom user commands (e.g., :Bench)
    │   ├── auto-commands.lua     # Yank highlight & cursor position restore
    │   └── pack.lua              # Declarative lazy-loading wrapper around vim.pack
    ├── extensions/               # User-written modules
    │   ├── bench/
    │   │   └── bench.lua         # Headless --startuptime benchmarker & floating stats UI
    │   ├── oil/
    │   │   └── dired.lua         # Emacs Dired-inspired virtual text & winbar layer for oil.nvim
    │   └── pick/
    │       ├── preview.lua       # Dynamic window resizing & input interception for mini.pick
    │       ├── harpoon.lua       # Bridge to send marked mini.pick items straight to Harpoon
    │       └── health.lua        # Interactive :checkhealth picker with debounced live preview
    └── plugins/
        └── *.lua                 # Declarative third-party plugin specs auto-discovered by config.pack
```

---

## What Makes This Setup Different

### 1. Declarative Native Lazy-Loading (`lua/config/pack.lua`)

Instead of an external plugin manager or scattered `vim.api.nvim_create_autocmd` boilerplate, `pack.lua` auto-discovers declarative specs in `lua/plugins/` and wraps `vim.pack.add` + `vim.cmd.packadd` with priority ordering, dependency resolution, `virtual` specs, and an on-demand `package.loaders` hook.

| Trigger | Mechanism | Loaded Plugins |
| :--- | :--- | :--- |
| `lazy = false` (or no trigger) | Eager at startup, sorted by `priority` | `rose-pine`, `mini.nvim`, `mini-pick` (virtual), `oil.nvim`, `lualine.nvim`, `nvim-treesitter` |
| `event = "VeryLazy"` | Scheduled after `UIEnter` | `blink.cmp`, `nvim-lspconfig`, `gitsigns.nvim`, `remark.nvim`, `quicker.nvim`, `cord.nvim`, `tiny-cmdline.nvim`, `mini-editing` & `mini-ui` (virtual) |
| `event` / `ft` | Single-shot autocmds with event replay & `ftdetect` | `tiny-inline-diagnostic.nvim` (`LspAttach`/`DiagnosticChanged`), `mdkite.nvim` (`ft = "markdown"`) |
| `keys` / `cmd` | Stub keymaps & user commands that load JIT | `harpoon2`, `conform.nvim`, `diffbandit.nvim`, `nvim-hlslens` |

### 2. Emacs Dired Mode for `oil.nvim` (`lua/extensions/oil/dired.lua`)

Rather than cluttering `oil.nvim`'s editable buffer text with metadata columns, `extensions/oil/dired.lua` hooks into `oil.util.set_highlights` and injects inline virtual text extmarks (`virt_text_pos = "inline"`) after each entry's `/id ` prefix.

- **Full `ls -l` metadata:** File type indicators (`d`, `l`, `-`), color-coded `rwx` permission bits, aligned human-readable sizes (`k`, `M`, `G`), and timestamps.
- **Dired winbar:** Displays the active directory path alongside live filesystem free space via `vim.uv.fs_statfs` (for example, `/path/to/dir: (142 GiB available)`).
- **Executable highlighting & buffer guards:** Highlights executable files (`bit.band(stat.mode, 73) ~= 0`) and protects Oil's hidden `/id ` prefixes from accidental `<BS>` or `X` edits.

### 3. Custom `mini.pick` Extensions (`lua/extensions/pick/`)

Built around `mini.pick`'s single-window design rather than fighting it.

- **Smart Preview Resizing (`extensions/pick/preview.lua`):** Dynamically scales the floating picker window between compact mode (`65% × 45%`) and preview mode (`85% × 75%`) when toggling preview (`<C-p>`). Intercepts `vim.fn.getcharstr` while previewing so `j`/`k`/`d`/`u`/`h`/`l` navigate and scroll the preview buffer directly, while supporting a locked preview-only mode (`start_preview`).
- **Picker-to-Harpoon Bridge (`extensions/pick/harpoon.lua`):** Press `<M-h>` inside any picker to batch-add all marked files (preserving line/column context) directly into your `harpoon2` list.
- **Live `:checkhealth` Picker (`extensions/pick/health.lua`):** `<leader>ch` opens a locked-preview picker over core healthchecks (`conform`, `nvim-treesitter`, `vim.lsp`), while `<leader>cH` indexes every available `:checkhealth` target—running `mod.check()` in-memory with a 120ms debounce and rendering syntax-highlighted results without leaving your buffer.

### 4. Built-in Startup Benchmarker (`lua/extensions/bench/bench.lua`)

Registered via `lua/config/commands.lua`, `:Bench [runs]` (defaults to 10) executes headless `nvim --startuptime` runs and renders a centered floating report (dismissible with `q` or `<Esc>`).

- **Timing statistics:** Low, Avg, Median, High, and StdDev across runs.
- **Config & memory telemetry:** Active/installed `vim.pack` plugin counts, per-plugin startup cost, recursive `vim.fs.dir` line and file counts, and live RSS memory footprint alongside `vim.uv` hardware specs.
- **IDE comparison:** Estimates total loading time saved over 1,000 launches compared against a 1.5s IDE baseline.

---

## Keymaps Cheat Sheet

`<Space>` is mapped as `<leader>`.

| Mode | Key | Action |
| :--- | :--- | :--- |
| `n` | `-` / `<leader>pv` | Open `oil.nvim` parent directory (Dired view) |
| `n` | `<C-p>` | `mini.pick` project files (`git` files in repos, fallback otherwise) |
| `n` | `<leader>pf` / `<leader>ps` | Pick all files / live grep |
| `n` | `<leader>pws` / `<leader>pWs` | Grep `<cword>` / `<cWORD>` |
| `n` | `<leader>vh` | Pick help tags |
| `n` | `<leader>ch` / `<leader>cH` | Interactive `:checkhealth` picker (core / all) |
| `n` | `<leader>a` / `<C-e>` | Harpoon add file / toggle quick menu |
| `n` | `<C-h>` / `<C-n>` / `<C-s>` / `<C-t>` | Harpoon jump to slots 1–4 |
| `n` | `gd` / `gD` / `gi` / `gt` / `K` | LSP definition, declaration, implementation, type, hover |
| `n` | `<leader>vca` / `<leader>vrn` / `<leader>vrr` | LSP code action, rename, references |
| `n` | `<leader>vd` / `<leader>vdy` | Open diagnostic float / yank line diagnostic to clipboard |
| `n, v` | `<leader>f` | Format buffer or range via `conform.nvim` (LSP fallback) |
| `n` | `/` / `?` / `*` / `#` / `n` / `N` | Search with `nvim-hlslens` match count on current match only |
| `n` | `<leader>m` | Toggle `mini.splitjoin` |
| `n` | `<leader>u` | Toggle built-in `nvim.undotree` |
| `n` | `<leader>db` | Open `diffbandit.nvim` commit panel |
| `n, v` | `<leader>rc` / `<leader>rd` | Add review comment / finish review via `remark.nvim` |
| `n` | `<C-q>` | Clear multicursor namespaces and search highlights |

> **Inside `mini.pick`:** `<C-j>` / `<C-k>` move selection, `<C-p>` toggles & resizes preview, `<M-q>` sends marked items to quickfix, and `<M-h>` sends marked items to Harpoon.
> **Inside `oil.nvim`:** `<leader>e` opens the current directory in Finder.
> **Commands:** `:Bench [runs]` runs the headless startup benchmark and opens the floating stats report.

---

## Roadmap / Next Up

Still a few things left to tinker with before next term starts:

- Remove code smells. Use `opt` over `config`.
