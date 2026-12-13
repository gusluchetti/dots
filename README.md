# dots
My dotfiles, managed using [chezmoi](https://www.chezmoi.io/). One repo, two kinds of machine:

| | Arch Linux (terminal only) | Windows 11 |
|---|---|---|
| Shell | zsh (`.zshrc`, `.zshenv`) | PowerShell profile |
| Shared | git, nvim, mise, eza, CS2 configs | git, nvim, mise, eza, CS2 configs |
| Only here | tmux | Windows Terminal settings, startup shortcuts (OBS replay buffer) |
| Packages | `scripts/arch.sh` (yay) | `scripts/windows.ps1` (winget) |

chezmoi checks which system it is on and applies only that column.

## New machine

Arch:

```bash
sudo pacman -Syu chezmoi git openssh
chezmoi init --apply gusluchetti/dots --ssh
```

Windows (PowerShell):

```powershell
winget install twpayne.chezmoi Git.Git
chezmoi init --apply gusluchetti/dots
```

The first run asks one question: **install packages on this machine?** Say yes on a fresh install and it installs everything in the package script. Say no on a machine that is already set up and it only writes config files.

## Secrets

Nothing secret is stored in plain text. API keys live in `.chezmoisecrets/` encrypted with [age](https://age-encryption.org/); the key that unlocks them is `~/.config/age/keys.txt`, which is **not** in this repo and has to be restored from the password manager. Without it, apply still works and just skips the secrets.

## Day to day

```
chezmoi edit ~/.zshrc     # edit a managed file
chezmoi diff              # what would change on this machine
chezmoi apply             # make it so
chezmoi update            # pull this repo and apply
```

## Windows extras

- CS2 configs are kept in `~/.config/cs2` and copied into the game folder on apply.
- Neovim's Windows config folder is linked to `~/.config/nvim`.
- Debloat is a manual step, not part of apply: see [`extras/reinstall-plan.md`](extras/reinstall-plan.md).