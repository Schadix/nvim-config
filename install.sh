#!/usr/bin/env bash
# Installer for https://github.com/Schadix/nvim-config (LazyVim + Spacemacs-style keys).
#
#   curl -fsSL https://raw.githubusercontent.com/Schadix/nvim-config/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/Schadix/nvim-config/main/install.sh | bash -s -- --minimal
#
# Supports macOS (Homebrew), Debian/Ubuntu (apt), Fedora (dnf) and Arch (pacman).
# Language servers, formatters, linters and the tree-sitter CLI are installed by Mason on first launch.
set -euo pipefail

REPO_URL="https://github.com/Schadix/nvim-config.git"
NVIM_MIN="0.11.2"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
BIN_DIR="$HOME/.local/bin"

MINIMAL=0
DRY_RUN=0

usage() {
  cat <<EOF
Usage: install.sh [options]

  --minimal   only install what Neovim itself needs (skip Go, Node, Python, jq, opa, gotests)
  --dry-run   print what would be done without changing anything
  -h, --help  show this help
EOF
}

for arg in "$@"; do
  case "$arg" in
    --minimal) MINIMAL=1 ;;
    --dry-run) DRY_RUN=1 ;;
    -h | --help) usage; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

info() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

run() {
  if [ "$DRY_RUN" = 1 ]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
  SUDO="sudo"
fi

version_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

nvim_version() {
  have nvim || return 1
  nvim --version | head -n1 | sed -E 's/^NVIM v?([0-9]+\.[0-9]+\.[0-9]+).*/\1/'
}

detect_os() {
  case "$(uname -s)" in
    Darwin) PM=brew ;;
    Linux)
      if have apt-get; then PM=apt
      elif have dnf; then PM=dnf
      elif have pacman; then PM=pacman
      else die "No supported package manager found (need apt, dnf or pacman)."
      fi
      ;;
    *) die "Unsupported OS: $(uname -s). Use macOS or Linux (on Windows: WSL)." ;;
  esac
  case "$(uname -m)" in
    x86_64 | amd64) ARCH=x86_64; ARCH_ALT=amd64 ;;
    arm64 | aarch64) ARCH=arm64; ARCH_ALT=arm64 ;;
    *) die "Unsupported architecture: $(uname -m)" ;;
  esac
}

install_packages() {
  local core=() langs=()
  case "$PM" in
    brew)
      have brew || die "Homebrew not found. Install it from https://brew.sh and re-run."
      if ! xcode-select -p >/dev/null 2>&1; then
        warn "Xcode command line tools missing (C compiler for tree-sitter). Run: xcode-select --install"
      fi
      core=(neovim git ripgrep fd fzf lazygit)
      langs=(go node python jq opa)
      run brew install "${core[@]}"
      [ "$MINIMAL" = 1 ] || run brew install "${langs[@]}"
      run brew install --cask font-jetbrains-mono-nerd-font || warn "Could not install the Nerd Font; install one manually."
      ;;
    apt)
      core=(git curl unzip tar gzip build-essential ripgrep fd-find fzf xclip)
      langs=(golang-go nodejs npm python3 python3-pip python3-venv jq)
      run $SUDO apt-get update
      run $SUDO apt-get install -y "${core[@]}"
      [ "$MINIMAL" = 1 ] || run $SUDO apt-get install -y "${langs[@]}"
      ;;
    dnf)
      core=(git curl unzip tar gzip gcc gcc-c++ make ripgrep fd-find fzf xclip)
      langs=(golang nodejs npm python3 python3-pip jq)
      run $SUDO dnf install -y "${core[@]}"
      [ "$MINIMAL" = 1 ] || run $SUDO dnf install -y "${langs[@]}"
      ;;
    pacman)
      core=(neovim git curl unzip tar gzip base-devel ripgrep fd fzf lazygit xclip)
      langs=(go nodejs npm python python-pip jq)
      run $SUDO pacman -S --needed --noconfirm "${core[@]}"
      [ "$MINIMAL" = 1 ] || run $SUDO pacman -S --needed --noconfirm "${langs[@]}"
      ;;
  esac
}

# Debian/Ubuntu ship the binary as `fdfind`.
link_fd() {
  if ! have fd && have fdfind; then
    run mkdir -p "$BIN_DIR"
    run ln -sf "$(command -v fdfind)" "$BIN_DIR/fd"
  fi
}

# Distro packages for Neovim are often older than LazyVim's minimum; use the official tarball then.
ensure_neovim_linux() {
  local current
  current="$(nvim_version || true)"
  if [ -n "$current" ] && version_ge "$current" "$NVIM_MIN"; then
    return
  fi
  info "Installing Neovim from the official release (found: ${current:-none}, need >= $NVIM_MIN)"
  local asset="nvim-linux-$ARCH" dest="$HOME/.local/opt"
  local tmp
  tmp="$(mktemp -d)"
  run mkdir -p "$dest" "$BIN_DIR"
  run curl -fsSL -o "$tmp/nvim.tar.gz" "https://github.com/neovim/neovim/releases/latest/download/$asset.tar.gz"
  run rm -rf "$dest/$asset"
  run tar -xzf "$tmp/nvim.tar.gz" -C "$dest"
  run ln -sf "$dest/$asset/bin/nvim" "$BIN_DIR/nvim"
  rm -rf "$tmp"
}

ensure_lazygit_linux() {
  if have lazygit; then
    return
  fi
  info "Installing lazygit from the official release"
  local tag tmp
  tag="$(curl -fsSL -o /dev/null -w '%{url_effective}' https://github.com/jesseduffield/lazygit/releases/latest)"
  tag="${tag##*/}"
  tmp="$(mktemp -d)"
  run mkdir -p "$BIN_DIR"
  run curl -fsSL -o "$tmp/lazygit.tar.gz" \
    "https://github.com/jesseduffield/lazygit/releases/download/$tag/lazygit_${tag#v}_Linux_$ARCH.tar.gz"
  run tar -xzf "$tmp/lazygit.tar.gz" -C "$tmp" lazygit
  run install -m 0755 "$tmp/lazygit" "$BIN_DIR/lazygit"
  rm -rf "$tmp"
}

# `SPC m t g` / `t G` in Go buffers shell out to gotests.
install_go_tools() {
  if [ "$MINIMAL" = 1 ]; then
    return
  fi
  if have go; then
    run go install github.com/cweill/gotests/gotests@latest
  else
    warn "go not found; skipping gotests."
  fi
}

install_config() {
  local script_dir=""
  if [ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ]; then
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
  fi

  if [ -n "$script_dir" ] && [ -d "$CONFIG_DIR" ] && [ "$script_dir" = "$(cd "$CONFIG_DIR" && pwd -P)" ]; then
    info "Config already in place at $CONFIG_DIR"
    return
  fi

  if [ -d "$CONFIG_DIR/.git" ] && git -C "$CONFIG_DIR" remote get-url origin 2>/dev/null | grep -q 'Schadix/nvim-config'; then
    info "Updating existing checkout in $CONFIG_DIR"
    run git -C "$CONFIG_DIR" pull --ff-only
    return
  fi

  if [ -e "$CONFIG_DIR" ] && [ -n "$(ls -A "$CONFIG_DIR" 2>/dev/null)" ]; then
    local backup
    backup="$CONFIG_DIR.bak.$(date +%Y%m%d%H%M%S)"
    info "Backing up existing config to $backup"
    run mv "$CONFIG_DIR" "$backup"
  fi

  info "Cloning config to $CONFIG_DIR"
  run git clone "$REPO_URL" "$CONFIG_DIR"
}

install_plugins() {
  if [ "$DRY_RUN" = 1 ]; then
    echo '[dry-run] nvim --headless "+Lazy! restore" +qa'
    return
  fi
  have nvim || { warn "nvim not on PATH yet; start a new shell and run nvim to install plugins."; return; }
  info "Installing plugins (pinned by lazy-lock.json)"
  nvim --headless "+Lazy! restore" +qa || warn "Plugin install failed; open nvim and run :Lazy"
}

main() {
  detect_os
  info "Detected: $PM ($ARCH)"

  install_packages
  link_fd
  if [ "$PM" = apt ] || [ "$PM" = dnf ]; then
    ensure_neovim_linux
    ensure_lazygit_linux
  fi
  export PATH="$BIN_DIR:$PATH"
  install_go_tools
  install_config
  install_plugins

  case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) warn "$BIN_DIR is not on your PATH; add it to your shell profile." ;;
  esac
  if have go && [[ ":$PATH:" != *":$(go env GOPATH)/bin:"* ]]; then
    warn "$(go env GOPATH)/bin is not on your PATH; add it so gotests is found."
  fi

  info "Done. Start Neovim with: nvim"
  echo "On first launch Mason installs language servers, formatters and the tree-sitter CLI in the background."
  echo "Set your terminal font to a Nerd Font for icons. Check health with :checkhealth"
}

main
