# PowerShell runs this file every time a new shell opens: the same job .zshrc does on Linux.
# Kept small on purpose. Every block is skipped when its tool is not installed.

# History search on Ctrl+p / Ctrl+n, like the zsh setup.
if (Get-Module -ListAvailable PSReadLine) {
    Set-PSReadLineKeyHandler -Chord 'Ctrl+p' -Function HistorySearchBackward
    Set-PSReadLineKeyHandler -Chord 'Ctrl+n' -Function HistorySearchForward
    Set-PSReadLineOption -HistoryNoDuplicates
}

# mise: node, bun, go, rust and uv versions (see ~/.config/mise/config.toml).
if (Get-Command mise -ErrorAction SilentlyContinue) {
    mise activate pwsh | Out-String | Invoke-Expression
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
