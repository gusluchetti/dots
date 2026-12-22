#!/bin/bash
# Runs as root inside a WSL Arch distro. Safe to run again: every step checks first.
#   1. pacman installs the minimum needed to create a user and run chezmoi
#   2. creates the user (wheel + sudo, zsh) and makes it the WSL default
#   3. runs chezmoi as that user, which installs everything else with yay
set -euo pipefail

user="${1:?usage: wsl.sh <username>}"
home="/home/$user"

echo "wsl: installing base packages with pacman..."
pacman -Syu --noconfirm --needed sudo git base-devel zsh openssh chezmoi

if ! id "$user" >/dev/null 2>&1; then
  echo "wsl: creating user $user"
  useradd -m -G wheel -s /usr/bin/zsh "$user"
  echo "wsl: choose a password for $user (sudo will ask for it)"
  passwd "$user"
fi
echo "%wheel ALL=(ALL) ALL" > /etc/sudoers.d/wheel
chmod 440 /etc/sudoers.d/wheel

# Default user and systemd (docker runs as a service), keeping whatever else is already in wsl.conf.
touch /etc/wsl.conf
grep -q '^systemd *= *true' /etc/wsl.conf || printf '\n[boot]\nsystemd=true\n' >> /etc/wsl.conf
if grep -q '^\[user\]' /etc/wsl.conf; then
  sed -i "/^\[user\]/,/^\[/ s/^default *=.*/default=$user/" /etc/wsl.conf
  grep -q "^default=$user" /etc/wsl.conf || sed -i "/^\[user\]/a default=$user" /etc/wsl.conf
else
  printf '\n[user]\ndefault=%s\n' "$user" >> /etc/wsl.conf
fi

# Keeps Windows .exe files runnable (Neovim's clipboard needs win32yank.exe). WSL only re-registers
# them through systemd-binfmt, which systemd skips while binfmt.d is empty.
mkdir -p /etc/binfmt.d
echo ':WSLInterop:M::MZ::/init:P' > /etc/binfmt.d/WSLInterop.conf

# The package install calls sudo many times. Let it through without a password
# while this script runs, and take that back when it ends, however it ends.
echo "$user ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/00-dots-setup
chmod 440 /etc/sudoers.d/00-dots-setup
trap 'rm -f /etc/sudoers.d/00-dots-setup' EXIT

echo "wsl: applying dotfiles as $user..."
sudo -u "$user" -H chezmoi init --apply gusluchetti/dots \
  --promptBool "Install packages on this machine (yes on a fresh install)=true"