# PowerShell runs this file every time a new shell opens: the same job .zshrc does on Linux.
# Kept small and fast on purpose. Every block is skipped when its tool is not installed.

# History search on Ctrl+p / Ctrl+n, like the zsh setup.
if (Get-Module PSReadLine) {
    Set-PSReadLineKeyHandler -Chord 'Ctrl+p' -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Chord 'Ctrl+n' -Function HistorySearchForward
    Set-PSReadLineOption -HistoryNoDuplicates
}

# mise: node, bun, go, rust and uv versions (see ~/.config/mise/config.toml).
# Its shims folder on PATH does the job. "mise activate" added two seconds to every new shell.
$miseShims = Join-Path $env:LOCALAPPDATA 'mise\shims'
if ((Test-Path $miseShims) -and ($env:Path -notlike "*$miseShims*")) {
    $env:Path = "$miseShims;$env:Path"
}

# eza: same listing aliases as on Linux.
if (Get-Command eza -ErrorAction SilentlyContinue) {
    $ezaParams = '--git', '--icons', '--classify', '--group-directories-first', '--time-style=long-iso', '--color-scale'
    Remove-Item Alias:ls -ErrorAction SilentlyContinue
    function ls { eza @ezaParams @args }
    function l { eza --git-ignore @ezaParams @args }
    function ll { eza --all --header --long @ezaParams @args }
    function lt { eza --tree @ezaParams @args }
}
