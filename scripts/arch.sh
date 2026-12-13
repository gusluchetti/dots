#!/bin/bash
set -euo pipefail

# Terminal-only Arch setup. No desktop environment.
echo "setting up arch..."
pkgs=(
  # core/deps
  git
  base-devel
  net-tools
  zsh
  curl
  wget
  man-db
  unzip
  ffmpeg
  fastfetch

  # dev
  chezmoi
  eza
  fzf
  ripgrep
  tmux
  findutils
  neovim
  lazygit
  mise
  age
  github-cli
)

echo "setting up yay, using it from now on"
if ! [ -x "$(type -p yay)" ]; then
  sudo pacman -S --noconfirm --needed git base-devel
  tmpdir=$(mktemp -d)
  git clone https://aur.archlinux.org/yay.git "$tmpdir/yay"
  (cd "$tmpdir/yay" && makepkg -si)
  rm -rf "$tmpdir"
fi

echo "downloading all packages..."
yay -Syu --noconfirm --needed "${pkgs[@]}"

if [ "$SHELL" != "/usr/bin/zsh" ]; then
  echo "changing shell to zsh..."
  chsh -s /usr/bin/zsh
fi
rm -f ~/.bash_history ~/.bash_logout ~/.bash_profile ~/.bashrc

echo "installing mise-managed tools..."
mise install

echo "done! open a new terminal for zsh."