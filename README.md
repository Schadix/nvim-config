# Neovim (LazyVim) with Spacemacs-style keys

`SPC` is the leader. `SPC m` (or just `,`) is the major-mode leader. Press `SPC` and wait: which-key shows everything.
`SPC ?` searches all keybindings. `fd` in insert mode = Escape (evil-escape).

Files: `lua/config/keymaps.lua` (global), `lua/config/major_mode.lua` (SPC m), `lua/plugins/spacemacs.lua` (re-homing LazyVim keys).
Languages: Go, Python, TypeScript/JS, Terraform, JSON, YAML (see `lua/config/lazy.lua`).

## Installation

### Quick install (macOS, Debian/Ubuntu, Fedora, Arch)

```sh
curl -fsSL https://raw.githubusercontent.com/Schadix/nvim-config/main/install.sh | bash
```

The script installs the dependencies below, backs up an existing `~/.config/nvim` to `~/.config/nvim.bak.<timestamp>`, clones this repo and installs the plugins. It may ask for your `sudo` password on Linux.
Read [`install.sh`](install.sh) first if you like. Options (pass with `bash -s -- <option>`): `--minimal` (Neovim essentials only, no language toolchains), `--dry-run` (print actions only).

### Manual install

```sh
mv ~/.config/nvim ~/.config/nvim.bak   # optional: keep your old config
git clone https://github.com/Schadix/nvim-config.git ~/.config/nvim
nvim
```

Plugins install automatically on first launch; Mason then installs language servers, formatters and the tree-sitter CLI in the background.

### Dependencies

| Needed for | Tools |
|------------|-------|
| Neovim itself | [Neovim](https://neovim.io) >= 0.11.2 (built with LuaJIT), `git`, a C compiler + `make` (tree-sitter parsers), `curl`, `unzip`, `tar`, `gzip` (Mason) |
| Search / git UI | `ripgrep`, `fd`, `fzf`, `lazygit` (`SPC g s`) |
| Clipboard (Linux) | `xclip` or `wl-clipboard` |
| Icons | a [Nerd Font](https://www.nerdfonts.com) set in your terminal |
| Go | `go` (gopls, delve, golangci-lint come via Mason); `gotests` for `SPC m t g` |
| TypeScript/JS | `node` + `npm` |
| Python | `python3` with `pip` and `venv` |
| JSON | `jq` (formatter) |
| Terraform | `terraform`, `tflint` (for `SPC m x ...`; install yourself, the script doesn't) |
| Rego | `opa` (formatter) |

Distro packages for Go and Node can be too old for the Mason-installed tools. If so, use `--minimal` and install the toolchains with your preferred version manager.

| Key | Meaning |
|-----|---------|
| `SPC SPC` | M-x (commands) |
| `SPC TAB` | last buffer |
| `SPC '` / `SPC !` | shell / shell command |
| `SPC /` `SPC *` | search project / symbol at point |
| `SPC ;` | comment operator |
| `SPC 0` `SPC 1..9` | file tree / window N |
| `SPC v` | expand region |
| `SPC b` | b b list, d kill, n/p next/prev, m kill others, N new, s scratch, h home, R revert, Y/P copy/replace whole buffer |
| `SPC e` | errors: l list, L project list, n/p next/prev, e explain |
| `SPC f` | f find, r recent, s save, S save all, t tree, j reveal, R rename, D delete, y y/d/n/r copy path, e d/k/m/p open config |
| `SPC g` | s status (lazygit), m dispatch, b blame, t/f h file history, f f git files, S/U stage/unstage file, h hunks |
| `SPC h` | d f/k/c/p describe, h help, l messages, n notifications, SPC extras |
| `SPC i` | k/j blank line above/below, u uuid |
| `SPC j` | j char, w word, l line, i symbol (imenu), b/f jump back/forward, = indent buffer |
| `SPC l` | layouts = tabs: n/p, c create, x kill, 1-9; s/S/l/d sessions |
| `SPC p` | f file, p switch project, b buffers, r recent, t tree, / search, ' shell, k kill project buffers |
| `SPC q` | q quit, s save+quit, Q quit without saving |
| `SPC r` | r registers, y yank ring, m marks, l resume last picker |
| `SPC s` | s swoop, p project, P project symbol, b open buffers, d dir, c clear highlight, h highlight symbol, e iedit-ish, j symbol |
| `SPC S` | spelling: s toggle, c correct, n/p next/prev, a add |
| `SPC t` | toggles: n numbers, r relative, l wrap, w whitespace, s diagnostics, h cursorline, i indent guides, f format-on-save, F fill column, z zen, - centered cursor |
| `SPC T s` | theme |
| `SPC w` | windows: / - split, d delete, m maximize, w/h/j/k/l move, H/J/K/L move window, = balance, x kill buffer+window, . transient |
| `SPC x` | text: d w trailing whitespace, l s/u/d sort/uniq/duplicate, t c/l transpose, w c count, J/K move line, u/U case (visual) |
| `SPC a` | l Lazy, m Mason, x extras, u undo tree |

## Major mode (`SPC m` / `,`)

Any LSP buffer: `= =` format, `= o` organize imports, `a a` code action, `g g/r/i/t/s/S` definition/refs/impl/type/symbols/workspace symbols,
`h h` doc, `h s` signature, `r r` rename, `r f` rename file, `b r/s/d` restart/stop/describe LSP, `T h` inlay hints.

Go/Python/TS/JS: `t t` nearest, `t b` file, `t p` package/dir, `t a` all, `t l` last, `t d` debug test, `t s/o/O/w/S` summary/output/panel/watch/stop;
`d b` breakpoint, `d d/c` continue, `d i/n/o` step into/over/out, `d t` terminate, `d u` UI, `d e` eval, `d r` run last.

Go: `g a` test/impl file, `i a/g/r` import add/goto/organize, `r f` fill struct, `x x` run package, `x f` run file, `x b/v/m` build/vet/tidy, `t g` generate test for func, `t G` all, `h d` go doc.
Terraform: `x i/v/p/f/l` init/validate/plan/fmt/tflint (no apply on purpose).
Python: `c c` run buffer, `s i` REPL, `V a` select virtualenv. TS/JS: `r a` add missing imports, `r F` fix all.

## Differences from Spacemacs worth knowing
- Vim has no `SPC w u` (winner-undo), `SPC n` (narrow) or `SPC k` (lisp); those prefixes are unused.
- LazyVim's own `SPC c`, `SPC u` (ui toggles), `SPC d` (debug), `SPC s*` extras still exist next to the Spacemacs ones.
- Re-run `bash ~/.config/nvim/install.sh` on a fresh machine/user to (re)install the dependencies.
