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

  # containers
  docker
  docker-buildx
  docker-compose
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
yay -Syu --sudoloop --noconfirm --needed "${pkgs[@]}"

if [ "$SHELL" != "/usr/bin/zsh" ]; then
  echo "changing shell to zsh..."
  chsh -s /usr/bin/zsh
fi

# Docker: start it now and on boot, and let this user run it without sudo.
# Being in the docker group is as good as being root on this machine.
sudo systemctl enable --now docker.service || echo "docker: could not start the service (no systemd here?)"
if ! id -nG "$USER" | grep -qw docker; then
  sudo usermod -aG docker "$USER"
  echo "docker: added $USER to the docker group. Log out and in again for it to apply."
fi

echo "done! open a new terminal for zsh."