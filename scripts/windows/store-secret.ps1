$ErrorActionPreference = 'Stop'
$path = Join-Path $PSScriptRoot 'client_secret.secure'
$secret = Read-Host -AsSecureString 'Paste the NEW Azure client secret (input is hidden)'
if ($secret.Length -eq 0) { throw 'Empty secret.' }
$encrypted = ConvertFrom-SecureString $secret
Set-Content -LiteralPath $path -Value $encrypted -Encoding ASCII
Write-Host "Saved encrypted secret to: $path"
Write-Host 'This file is DPAPI-encrypted for the current Windows user only.'
