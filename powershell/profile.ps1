# PowerShell profile, kept in the nvim config repo.
# Loaded from $PROFILE with: . "$env:LOCALAPPDATA\nvim\powershell\profile.ps1"

fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression

# Autosuggest from history (needs PSReadLine 2.1+). Skipped when output is
# redirected (scripts, tool-spawned shells), where PSReadLine rejects it.
if (-not [Console]::IsOutputRedirected) {
    Set-PSReadLineOption -PredictionSource History
    Set-PSReadLineOption -PredictionViewStyle ListView   # dropdown list; use InlineView for single grey text
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
}

# Copy "cd <current dir>" to the clipboard, quoting paths with whitespace.
function cpwd {
    $p = (Get-Location).Path
    if ($p -match '\s') { $p = "`"$p`"" }
    Set-Clipboard "cd $p"
}

oh-my-posh init pwsh --config 'https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/refs/heads/main/themes/negligible.omp.json' | Invoke-Expression
