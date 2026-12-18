#!/bin/bash
# Runs as root inside a WSL Arch distro. Safe to run again: every step checks first.
#   1. pacman installs the minimum needed to create a user and run chezmoi
#   2. creates the user (wheel + sudo, zsh) and makes it the WSL default
#   3. if work was done as root before, copies it into the new home
#   4. runs chezmoi as that user, which installs everything else with yay
set -euo pipefail

user="${1:?usage: wsl.sh <username>}"
home="/home/$user"

echo "wsl: installing base packages with pacman..."
pacman -Syu --noconfirm --needed sudo git base-devel zsh openssh chezmoi rsync

created=false
if ! id "$user" >/dev/null 2>&1; then
  echo "wsl: creating user $user"
  useradd -m -G wheel -s /usr/bin/zsh "$user"
  echo "wsl: choose a password for $user (sudo will ask for it)"
  passwd "$user"
  created=true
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

# A distro that was used as root has its repos and keys in /root. Copy them over once.
# Nothing is removed from /root: check the new home, then delete the old copies by hand.
if $created && [ -n "$(ls -A /root 2>/dev/null)" ]; then
  echo "wsl: /root has $(du -sh /root | cut -f1) of files from working as root."
  read -r -p "wsl: copy them into $home? [y/N] " answer
  if [[ "$answer" =~ ^[Yy]$ ]]; then
    rsync -a --info=progress2 /root/ "$home/"
    chown -R "$user:$user" "$home"
    echo "wsl: copied. /root was left untouched."
  fi
fi

echo "wsl: applying dotfiles as $user..."
sudo -u "$user" -H chezmoi init --apply gusluchetti/dots \
  --promptBool "Install packages on this machine (yes on a fresh install)=true"