$ErrorActionPreference = 'Stop'
$base = $PSScriptRoot
$pidPath = Join-Path $base 'runtime\service.pid'
$existing = $null
if (Test-Path -LiteralPath $pidPath) {
    $saved = (Get-Content -LiteralPath $pidPath -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($saved -match '^\d+$') {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$saved" -ErrorAction SilentlyContinue
        if ($p -and $p.Name -eq 'python.exe' -and $p.CommandLine -like '*usage-service.py*') {
            Write-Host "Azure usage service already running: $saved"
            exit 0
        }
    }
}
$python = $null
$configPath = Join-Path $base 'config.json'
if (Test-Path -LiteralPath $configPath) {
    try {
        $cfg = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($cfg.pythonExe -and (Test-Path -LiteralPath $cfg.pythonExe)) {
            $python = $cfg.pythonExe
        }
    } catch { }
}
if (-not $python) {
    $python = (Get-Command python -ErrorAction Stop).Source
}
& $python -c "import requests" 2>$null
if ($LASTEXITCODE -ne 0) {
    throw "Python at $python lacks requests"
}
$service = Join-Path $base 'usage-service.py'
$secure = Get-Content -LiteralPath (Join-Path $base 'client_secret.secure') | ConvertTo-SecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
try { $env:AZURE_CLIENT_SECRET = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
$proc = Start-Process -FilePath $python -ArgumentList @($service) -WindowStyle Hidden -PassThru -RedirectStandardOutput (Join-Path $base 'logs\stdout.log') -RedirectStandardError (Join-Path $base 'logs\stderr.log')
Set-Content -LiteralPath $pidPath -Value $proc.Id -Encoding ASCII
Remove-Item Env:AZURE_CLIENT_SECRET -ErrorAction SilentlyContinue
Write-Host "Azure usage service started: $($proc.Id)"
