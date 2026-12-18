param([switch]$Elevated)

# The winget installs run in one admin window, so Windows asks for permission once
# and not once per installer. Everything after that runs as the normal user.
if (-not $Elevated) {
    $shell = (Get-Process -Id $PID).Path
    Start-Process $shell -Verb RunAs -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Elevated'
} else {

# SSH: already present on current Windows 11
if (-not (Get-Command ssh -ErrorAction SilentlyContinue)) {
    Get-WindowsCapability -Online -Name 'OpenSSH.Client*' | Add-WindowsCapability -Online
}

# microsoft things
winget install --silent --accept-package-agreements --accept-source-agreements `
--disable-interactivity Microsoft.PowerShell Microsoft.Office `
Microsoft.PowerToys Microsoft.VisualStudio.2022.BuildTools

# main
winget install --silent --accept-package-agreements --accept-source-agreements `
--disable-interactivity gerardog.gsudo aria2.aria2 Git.Git GitHub.cli `
jdx.mise FiloSottile.age eza-community.eza `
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

exit 0
}

# vibranceGUI has no winget package. This is SteffenCarlsen's fork, which works
# with NVIDIA and AMD drivers installed side by side.
$vibranceDir = "$env:LOCALAPPDATA\Programs\vibranceGUI"
$vibranceExe = "$vibranceDir\vibrance.GUI.exe"
if (-not (Test-Path $vibranceExe)) {
    New-Item -ItemType Directory -Force -Path $vibranceDir | Out-Null
    $release = Invoke-RestMethod "https://api.github.com/repos/SteffenCarlsen/vibranceGUI/releases/latest"
    $exeUrl = ($release.assets | Where-Object name -eq 'vibrance.GUI.exe').browser_download_url
    $sumUrl = ($release.assets | Where-Object name -eq 'SHA256SUMS.txt').browser_download_url
    Invoke-WebRequest -Uri $exeUrl -OutFile $vibranceExe -UseBasicParsing
    $expected = ((Invoke-RestMethod $sumUrl) -split '\s+')[0]
    if ((Get-FileHash $vibranceExe -Algorithm SHA256).Hash -ne $expected) {
        Remove-Item $vibranceExe
        Write-Host "vibranceGUI: checksum mismatch, download removed" -ForegroundColor Red
    }
}

# tools from ~/.config/mise/config.toml
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
if (Get-Command mise -ErrorAction SilentlyContinue) { mise install }

echo "`nWindows app installation complete. A restart may be needed."
