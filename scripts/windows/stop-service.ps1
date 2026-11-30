$ErrorActionPreference = 'Stop'
$base = $PSScriptRoot
$pidPath = Join-Path $base 'runtime\service.pid'
if (Test-Path -LiteralPath $pidPath) {
    $saved = (Get-Content -LiteralPath $pidPath | Select-Object -First 1)
    if ($saved -match '^\d+$') {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$saved" -ErrorAction SilentlyContinue
        if ($p -and $p.Name -eq 'python.exe' -and $p.CommandLine -like '*usage-service.py*') {
            Stop-Process -Id ([int]$saved) -Force -ErrorAction SilentlyContinue
            Write-Host "Stopped Azure usage service: $saved"
        }
    }
    Remove-Item -LiteralPath $pidPath -Force -ErrorAction SilentlyContinue
}
