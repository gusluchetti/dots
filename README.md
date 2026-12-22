# dots
My dotfiles, managed with [chezmoi](https://www.chezmoi.io/). The same repo sets up Arch Linux and Windows 11.

| | Arch Linux (terminal only) | Windows 11 |
|---|---|---|
| Shell | zsh | PowerShell profile |
| Shared | git, nvim, mise, eza, Claude Code | git, nvim, mise, eza, Claude Code |
| Containers | docker, buildx, compose; your user is in the `docker` group | none (use the WSL one) |
| Only here | tmux | CS2 configs, Windows Terminal settings, startup shortcuts, WinUtil debloat |
| Packages | `scripts/arch.sh` (pacman for the basics, then yay) | `scripts/windows.ps1` (winget) |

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

The first run asks a few questions and remembers the answers:

1. Run the WinUtil debloat, and with which preset? (Windows only)
2. Set up Arch Linux in WSL, and under which username? (Windows only)
3. Install packages?

Answer yes to all on a fresh install. Answer no on a machine that is already set up and chezmoi only writes config files.

The full Windows reinstall checklist is in [`extras/reinstall-plan.md`](extras/reinstall-plan.md).

## Day to day

```
chezmoi edit ~/.zshrc     # edit a managed file
chezmoi diff              # show what would change on this machine
chezmoi apply             # apply it
chezmoi update            # pull this repo and apply
```

## Windows notes

- CS2 configs live in `~/.config/cs2`. The files in the game folder are symlinks to them, which needs Developer Mode turned on.
- Neovim's Windows config folder is a link to `~/.config/nvim`.
- The WSL step installs the `archlinux` distro if it is missing, creates the user, makes it the default and runs this same repo inside it.
- The debloat step applies one of WinUtil's built-in presets (Standard, Minimal or Advanced, asked at init). A custom export saved as `extras/winutil.json` is used instead when it exists.

## Secrets

There are none in this repo. chezmoi is configured for [age](https://age-encryption.org/) encryption, so a secret added later goes into `.chezmoisecrets/` encrypted. The key that decrypts it is `~/.config/age/keys.txt` and it is kept in the password manager.