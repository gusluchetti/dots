param([switch]$Elevated)

$packages = @(
    # microsoft things
    'Microsoft.PowerShell', 'Microsoft.Office', 'Microsoft.PowerToys', 'Microsoft.VisualStudio.2022.BuildTools'

    # main
    'gerardog.gsudo', 'aria2.aria2', 'Git.Git', 'GitHub.cli', 'jdx.mise', 'FiloSottile.age', 'eza-community.eza'
    'Neovim.Neovim', '7zip.7zip', 'VideoLAN.VLC', 'Anki.Anki', 'Klocman.BulkCrapUninstaller'
    'MoritzBunkus.MKVToolNix', 'AntibodySoftware.WizTree', 'AntibodySoftware.WizFile'
    'HandBrake.HandBrake.CLI', 'Obsidian.Obsidian', 'Wagnardsoft.DisplayDriverUninstaller'
    'OBSProject.OBSStudio', 'Guru3D.Afterburner', 'Guru3D.RTSS', 'MatthiasZronek.BenchMate'
    'OPAutoClicker.OPAutoClicker', 'Logitech.OnboardMemoryManager', 'IrfanSkiljan.IrfanView'
    'xanderfrangos.twinkletray'

    # misc
    'Valve.Steam', 'smartfrigde.Legcord', 'FACEITLTD.FACEITAC', 'ppy.osu', 'Mozilla.Firefox'
    'Hawaii_Beach.TinyNvidiaUpdateChecker'
)

# Only what is missing gets installed. Installed apps are left alone, not upgraded.
$export = Join-Path $env:TEMP 'dots-winget-export.json'
winget export -o $export --accept-source-agreements --disable-interactivity | Out-Null
$installed = @((Get-Content $export -Raw | ConvertFrom-Json).Sources.Packages.PackageIdentifier)
Remove-Item $export -ErrorAction SilentlyContinue
$missing = @($packages | Where-Object { $_ -notin $installed })
$needSsh = -not (Get-Command ssh -ErrorAction SilentlyContinue)

if ($Elevated) {
    if ($needSsh) { Get-WindowsCapability -Online -Name 'OpenSSH.Client*' | Add-WindowsCapability -Online }
    foreach ($package in $missing) {
        if ($package -eq 'Microsoft.VisualStudio.2022.BuildTools') {
            # On its own this package installs no compiler. Add the C++ workload, which Rust and native Node modules need.
            winget install --id $package --exact --no-upgrade --accept-package-agreements --accept-source-agreements --disable-interactivity `
                --override '--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
            continue
        }
        winget install --id $package --exact --no-upgrade --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
    }
    exit 0
}

# The installs run in one admin window, so Windows asks for permission once
# and not once per installer. With nothing to install there is no prompt at all.
if ($missing.Count -eq 0 -and -not $needSsh) {
    Write-Host 'winget: everything on the list is already installed'
} else {
    Write-Host "winget: installing $($missing -join ', ')"
    $shell = (Get-Process -Id $PID).Path
    Start-Process $shell -Verb RunAs -Wait -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Elevated'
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

echo "`nWindows app installation complete. A restart may be needed."
