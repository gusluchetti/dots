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

# Default user, keeping whatever else is already in wsl.conf.
touch /etc/wsl.conf
if grep -q '^\[user\]' /etc/wsl.conf; then
  sed -i "/^\[user\]/,/^\[/ s/^default *=.*/default=$user/" /etc/wsl.conf
  grep -q "^default=$user" /etc/wsl.conf || sed -i "/^\[user\]/a default=$user" /etc/wsl.conf
else
  printf '\n[user]\ndefault=%s\n' "$user" >> /etc/wsl.conf
fi

echo "wsl: applying dotfiles as $user..."
sudo -u "$user" -H chezmoi init --apply gusluchetti/dots \
  --promptBool "Install packages on this machine (yes on a fresh install)=true"