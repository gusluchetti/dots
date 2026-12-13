# SSH
Get-WindowsCapability -Online -Name 'OpenSSH.Client*' | Add-WindowsCapability -Online

# microsoft things
winget install --silent --accept-package-agreements --accept-source-agreements `
--disable-interactivity Microsoft.PowerShell Microsoft.Office `
Microsoft.PowerToys Microsoft.VisualStudio.2022.BuildTools

# main
winget install --silent --accept-package-agreements --accept-source-agreements `
--disable-interactivity gerardog.gsudo aria2.aria2 Git.Git GitHub.cli `
twpayne.chezmoi jdx.mise FiloSottile.age eza-community.eza `
Neovim.Neovim 7zip.7zip VideoLAN.VLC Anki.Anki Klocman.BulkCrapUninstaller `
MoritzBunkus.MKVToolNix AntibodySoftware.WizTree AntibodySoftware.WizFile `
HandBrake.HandBrake.CLI Obsidian.Obsidian Wagnardsoft.DisplayDriverUninstaller `
OBSProject.OBSStudio Guru3D.Afterburner Guru3D.RTSS MatthiasZronek.BenchMate `
OPAutoClicker.OPAutoClicker Logitech.OnboardMemoryManager IrfanSkiljan.IrfanView `
xanderfrangos.twinkletray

# misc
winget install --silent --accept-package-agreements --accept-source-agreements `
--disable-interactivity Valve.Steam smartfrigde.Legcord FACEITLTD.FACEITAC ppy.osu `
Mozilla.Firefox PeterPawlowski.foobar2000 PeterPawlowski.foobar2000.EncoderPack `
Hawaii_Beach.TinyNvidiaUpdateChecker

# vibranceGUI has no winget package
$vibranceDir = "$env:LOCALAPPDATA\Programs\vibranceGUI"
$vibranceExe = "$vibranceDir\vibranceGUI.exe"
if (-not (Test-Path $vibranceExe)) {
    New-Item -ItemType Directory -Force -Path $vibranceDir | Out-Null
    Invoke-WebRequest -Uri "https://github.com/juv/vibranceGUI/releases/download/v2.5.0/vibranceGUI.exe" -OutFile $vibranceExe -UseBasicParsing
}

# tools from ~/.config/mise/config.toml
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (Get-Command mise -ErrorAction SilentlyContinue) { mise install }

echo "`nWindows app installation complete. A restart may be needed."
