param(
    [Parameter(Mandatory = $true)]
    [string]$ProfileName,
    [string]$ClashDataDir = (Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev'),
    [string]$ClashExe = ''
)

$ErrorActionPreference = 'Stop'
$profilesPath = Join-Path $ClashDataDir 'profiles.yaml'
if (-not (Test-Path -LiteralPath $profilesPath)) { throw "profiles.yaml not found: $profilesPath" }
if (-not $ClashExe) {
    $running = Get-Process -Name 'clash-verge' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($running) { $ClashExe = $running.Path }
}
if (-not $ClashExe) { throw 'Clash Verge executable not found; pass -ClashExe <path>' }

$text = Get-Content -LiteralPath $profilesPath -Raw -Encoding UTF8
if ($text -notmatch '(?m)^current:\s*(\S+)\s*$') { throw 'No current profile in profiles.yaml' }
$currentUid = $Matches[1]

$lines = Get-Content -LiteralPath $profilesPath -Encoding UTF8
$items = @()
$current = $null
foreach ($line in $lines) {
    if ($line -match '^- uid:\s*(\S+)\s*$') {
        if ($current) { $items += $current }
        $current = [pscustomobject]@{ Uid = $Matches[1]; Name = '' }
        continue
    }
    if ($current -and $line -match '^\s+name:\s*(.+?)\s*$') {
        $name = $Matches[1].Trim("'").Trim('"')
        if ($name -ne 'null') { $current.Name = $name }
    }
}
if ($current) { $items += $current }

$target = $items | Where-Object { $_.Name -eq $ProfileName } | Select-Object -First 1
if (-not $target) {
    $available = ($items | Where-Object { $_.Name } | ForEach-Object { $_.Name }) -join ', '
    throw "Profile not found: $ProfileName. Available: $available"
}

$backup = "$profilesPath.bak.$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item -LiteralPath $profilesPath -Destination $backup -Force

Get-Process -Name 'clash-verge' -ErrorAction SilentlyContinue | Stop-Process -Force
for ($i = 0; $i -lt 40; $i++) {
    if (-not (Get-Process -Name 'clash-verge' -ErrorAction SilentlyContinue)) { break }
    Start-Sleep -Milliseconds 250
}

$updated = [regex]::Replace($text, '(?m)^current:\s*\S+\s*$', "current: $($target.Uid)")
[System.IO.File]::WriteAllText($profilesPath, $updated, (New-Object System.Text.UTF8Encoding($false)))
Start-Process -FilePath $ClashExe -WindowStyle Minimized
Start-Sleep -Seconds 8

$check = Get-Content -LiteralPath $profilesPath -Raw -Encoding UTF8
if ($check -notmatch "(?m)^current:\s*$([regex]::Escape($target.Uid))\s*$") {
    throw 'Profile switch did not persist'
}
Write-Host "Switched to $ProfileName ($($target.Uid))"
Write-Host "Backup: $backup"
