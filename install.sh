#!/usr/bin/env bash
# Activates the dotfiles on a new machine: installs the Homebrew dependencies
# and creates the symlinks. Safe to run again: correct links are left alone and
# existing files are backed up instead of being overwritten.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Files and directories to symlink, relative to both the repo and $HOME
LINKS=(
  .zshrc
  .config/starship.toml
  .vimrc
  .vim/colors/github_dark_dimmed.vim
  .hammerspoon/init.lua
)

BREW_FORMULAS=(
  fzf
  openjdk
  rbenv
  starship
  zsh-syntax-highlighting
)

# Casks and the app each one installs, to detect apps installed outside Homebrew
BREW_CASKS=(
  "hammerspoon:Hammerspoon.app"
)

FONTS_DIR="$HOME/Library/Fonts"
FONT_STYLES=(Regular Bold Italic "Bold Italic")
FONT_URL="https://github.com/romkatv/powerlevel10k-media/raw/master"

SECRETS_FILE="$HOME/.secrets"

info() { printf '\033[34m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[33mWarning:\033[0m %s\n' "$1"; }

install_brew_formulas() {
  if ! command -v brew >/dev/null 2>&1; then
    warn "Homebrew is not installed, skipping formulas (see https://brew.sh)"
    return
  fi
  for formula in "${BREW_FORMULAS[@]}"; do
    if brew list --formula "$formula" >/dev/null 2>&1; then
      info "$formula already installed"
    else
      info "Installing $formula"
      brew install "$formula"
    fi
  done
}

install_brew_casks() {
  if ! command -v brew >/dev/null 2>&1; then
    warn "Homebrew is not installed, skipping casks (see https://brew.sh)"
    return
  fi
  for entry in "${BREW_CASKS[@]}"; do
    local cask="${entry%%:*}"
    local app="${entry#*:}"
    if brew list --cask "$cask" >/dev/null 2>&1 || [ -d "/Applications/$app" ]; then
      info "$cask already installed"
    else
      info "Installing $cask"
      brew install --cask "$cask"
    fi
  done
}

# MesloLGS NF, the terminal font used by the iTerm2 profile
install_fonts() {
  mkdir -p "$FONTS_DIR"
  for style in "${FONT_STYLES[@]}"; do
    local file="MesloLGS NF $style.ttf"
    if [ -f "$FONTS_DIR/$file" ]; then
      info "$file already installed"
    else
      info "Installing $file"
      curl -fsSL "$FONT_URL/${file// /%20}" -o "$FONTS_DIR/$file"
    fi
  done
}

# Usage: link <path in repo> [destination], defaults to the same path in $HOME
link() {
  local src="$DOTFILES_DIR/$1"
  local dst="${2:-$HOME/$1}"

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    info "$dst already linked"
    return
  fi

  mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    local backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    warn "$dst exists, moved to $backup"
    mv "$dst" "$backup"
  fi
  ln -s "$src" "$dst"
  info "Linked $dst -> $src"
}

# Untracked file sourced by .zshrc, holds tokens and other machine-specific secrets
create_secrets_file() {
  if [ -e "$SECRETS_FILE" ]; then
    info "$SECRETS_FILE already exists"
  else
    (umask 077 && touch "$SECRETS_FILE")
    info "Created $SECRETS_FILE"
  fi
}

install_brew_formulas
install_brew_casks
install_fonts

for path in "${LINKS[@]}"; do
  link "$path"
done
link vsc-settings.json "$HOME/Library/Application Support/Code/User/settings.json"
create_secrets_file

if [ ! -s "$HOME/.nvm/nvm.sh" ]; then
  warn "nvm is not installed, see https://github.com/nvm-sh/nvm#installing-and-updating"
fi

cat <<EOF

Done. Remaining manual steps:
  * iTerm2: import iterm2-profile.json under Settings > Profiles > Other Actions > Import JSON Profiles
  * Hammerspoon: launch it and allow it under System Settings > Privacy & Security > Accessibility
  * Open a new terminal to load the shell configuration
EOF
