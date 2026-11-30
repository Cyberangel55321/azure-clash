$ErrorActionPreference = 'Continue'
Write-Host '== azure-clash doctor =='

$clashData = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev'
$checks = [ordered]@{}
$checks['python'] = (Get-Command python -ErrorAction SilentlyContinue) -ne $null
$checks['ssh'] = (Get-Command ssh -ErrorAction SilentlyContinue) -ne $null
$checks['curl'] = (Get-Command curl.exe -ErrorAction SilentlyContinue) -ne $null
$checks['clash_data_dir'] = Test-Path -LiteralPath $clashData
$checks['profiles_yaml'] = Test-Path -LiteralPath (Join-Path $clashData 'profiles.yaml')
$checks['clash_process'] = (Get-Process -Name 'clash-verge' -ErrorAction SilentlyContinue) -ne $null
$checks['port_1081'] = (Get-NetTCPConnection -LocalPort 1081 -State Listen -ErrorAction SilentlyContinue) -ne $null
$checks['usage_service'] = $false

try {
    $response = Invoke-WebRequest -Uri 'http://127.0.0.1:18090/azure.yaml' -UseBasicParsing -TimeoutSec 5
    $checks['usage_service'] = $response.StatusCode -eq 200
    Write-Host ('subscription-userinfo: ' + $response.Headers['subscription-userinfo'])
} catch {
    Write-Host ('usage service: ' + $_.Exception.Message)
}

foreach ($key in $checks.Keys) {
    Write-Host ('{0,-18} {1}' -f $key, $checks[$key])
}
