param(
    [switch]$Once,
    [switch]$ForceAzure,
    [switch]$ForceStop
)

$ErrorActionPreference = 'Stop'
$ScriptDir = $PSScriptRoot
$BaseDir = Split-Path -Parent $ScriptDir
$ConfigPath = Join-Path $BaseDir 'config\watchdog.json'
$RuntimeDir = Join-Path $BaseDir 'runtime'
$LogDir = Join-Path $BaseDir 'logs'
$MonitorDir = Join-Path $BaseDir 'monitor'
$StatePath = Join-Path $RuntimeDir 'state.json'
$StateJsPath = Join-Path $MonitorDir 'state.js'
$WatchdogPidPath = Join-Path $RuntimeDir 'watchdog.pid'
$TunnelPidPath = Join-Path $RuntimeDir 'tunnel.pid'
$LogPath = Join-Path $LogDir 'watchdog.log'
$SshOutPath = Join-Path $LogDir 'ssh.stdout.log'
$SshErrPath = Join-Path $LogDir 'ssh.stderr.log'

foreach ($dir in @($RuntimeDir, $LogDir, $MonitorDir)) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
}

$settings = Get-Content -LiteralPath $ConfigPath -Raw | ConvertFrom-Json
$mutex = New-Object System.Threading.Mutex($false, 'Local\ClashAzureTunnelWatchdog')
$hasMutex = $mutex.WaitOne(0)
if (-not $hasMutex) {
    exit 0
}

function Write-Log {
    param([string]$Message)
    if (Test-Path -LiteralPath $LogPath) {
        $size = (Get-Item -LiteralPath $LogPath).Length
        if ($size -gt 1048576) {
            Move-Item -LiteralPath $LogPath -Destination "$LogPath.1" -Force
        }
    }
    $line = "{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
    Add-Content -LiteralPath $LogPath -Value $line -Encoding UTF8
}

function Get-PhysicalBindAddress {
    try {
        $configs = Get-NetIPConfiguration | Where-Object {
            $_.IPv4DefaultGateway -ne $null -and
            $_.NetAdapter.Status -eq 'Up' -and
            $_.InterfaceAlias -notmatch 'Meta|TAP|VMnet|vEthernet|Bluetooth'
        }
        foreach ($item in $configs) {
            foreach ($address in $item.IPv4Address) {
                if ($address.IPAddress -and $address.IPAddress -notlike '169.254.*') {
                    return $address.IPAddress
                }
            }
        }
    } catch {
        Write-Log "physical bind detection failed: $($_.Exception.Message)"
    }
    return $null
}

function Test-TunnelCommandLine {
    param([string]$CommandLine)
    if (-not $CommandLine) {
        return $false
    }
    $localTarget = "127.0.0.1:$($settings.localPort):127.0.0.1:$($settings.remotePort)"
    return $CommandLine.Contains($localTarget) -and $CommandLine.Contains($settings.sshConfig)
}

function Get-TunnelPids {
    $result = New-Object System.Collections.Generic.List[int]
    if (Test-Path -LiteralPath $TunnelPidPath) {
        $saved = (Get-Content -LiteralPath $TunnelPidPath -ErrorAction SilentlyContinue | Select-Object -First 1)
        if ($saved -match '^\d+$') {
            $process = Get-CimInstance Win32_Process -Filter "ProcessId=$saved" -ErrorAction SilentlyContinue
            if ($process -and $process.Name -eq 'ssh.exe' -and (Test-TunnelCommandLine $process.CommandLine)) {
                $result.Add([int]$saved)
            }
        }
    }
    $sshProcesses = Get-CimInstance Win32_Process -Filter "Name='ssh.exe'" -ErrorAction SilentlyContinue
    foreach ($process in $sshProcesses) {
        $pidValue = [int]$process.ProcessId
        if ((Test-TunnelCommandLine $process.CommandLine) -and -not $result.Contains($pidValue)) {
            $result.Add($pidValue)
        }
    }
    return $result
}

function Get-LocalListener {
    return Get-NetTCPConnection -LocalPort $settings.localPort -State Listen -ErrorAction SilentlyContinue |
        Select-Object -First 1
}

function Stop-Tunnel {
    $pids = Get-TunnelPids
    foreach ($pidValue in $pids) {
        try {
            Stop-Process -Id $pidValue -Force -ErrorAction SilentlyContinue
            Write-Log "stopped tunnel pid=$pidValue"
        } catch {
            Write-Log "failed to stop tunnel pid=${pidValue}: $($_.Exception.Message)"
        }
    }
    Start-Sleep -Milliseconds 500
    Remove-Item -LiteralPath $TunnelPidPath -Force -ErrorAction SilentlyContinue
    return (Get-LocalListener)
}

function Start-Tunnel {
    $listener = Get-LocalListener
    if ($listener) {
        $listenerPid = [int]$listener.OwningProcess
        $process = Get-CimInstance Win32_Process -Filter "ProcessId=$listenerPid" -ErrorAction SilentlyContinue
        if ($process -and $process.Name -eq 'ssh.exe' -and (Test-TunnelCommandLine $process.CommandLine)) {
            Set-Content -LiteralPath $TunnelPidPath -Value $listenerPid -Encoding ASCII
            return $true
        }
        Write-Log "port $($settings.localPort) is occupied by pid=$listenerPid; refusing to kill it"
        return $false
    }

    $existingPids = @(Get-TunnelPids)
    if ($existingPids.Count -gt 0) {
        Write-Log "stopping stale tunnel process(es): $($existingPids -join ',')"
        foreach ($pidValue in $existingPids) {
            Stop-Process -Id $pidValue -Force -ErrorAction SilentlyContinue
        }
        Remove-Item -LiteralPath $TunnelPidPath -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
    }

    $bindAddress = Get-PhysicalBindAddress
    if (-not $bindAddress) {
        Write-Log 'no physical bind address found; tunnel may be captured by TUN'
    }

    $sshExe = (Get-Command ssh.exe -ErrorAction Stop).Source
    $arguments = @(
        '-N',
        '-o', 'BatchMode=yes',
        '-o', 'ExitOnForwardFailure=yes',
        '-o', 'ServerAliveInterval=30',
        '-o', 'ServerAliveCountMax=3',
        '-L', "127.0.0.1:$($settings.localPort):127.0.0.1:$($settings.remotePort)",
        '-F', $settings.sshConfig,
        $settings.sshHost
    )
    if ($bindAddress) {
        $arguments = @('-b', $bindAddress) + $arguments
    }

    $process = Start-Process -FilePath $sshExe -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput $SshOutPath -RedirectStandardError $SshErrPath
    Set-Content -LiteralPath $TunnelPidPath -Value $process.Id -Encoding ASCII
    for ($attempt = 0; $attempt -lt 24; $attempt++) {
        Start-Sleep -Milliseconds 250
        if ($process.HasExited) {
            Write-Log "tunnel exited immediately pid=$($process.Id)"
            Remove-Item -LiteralPath $TunnelPidPath -Force -ErrorAction SilentlyContinue
            return $false
        }
        if (Get-LocalListener) {
            Write-Log "started tunnel pid=$($process.Id) bind=$bindAddress"
            return $true
        }
    }
    Write-Log "tunnel started but port $($settings.localPort) is not listening"
    Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $TunnelPidPath -Force -ErrorAction SilentlyContinue
    return $false
}

function Get-ClashState {
    $profilesPath = Join-Path $settings.clashDataDir 'profiles.yaml'
    $vergePath = Join-Path $settings.clashDataDir 'verge.yaml'
    $currentUid = ''
    $currentName = ''
    $currentType = ''
    $tunEnabled = $false

    try {
        $lines = Get-Content -LiteralPath $profilesPath -Encoding UTF8 -ErrorAction Stop
        $inCurrent = $false
        foreach ($line in $lines) {
            if ($line -match '^current:\s*(\S+)\s*$') {
                $currentUid = $Matches[1]
                continue
            }
            if ($line -match '^- uid:\s*(\S+)\s*$') {
                $inCurrent = ($Matches[1] -eq $currentUid)
                continue
            }
            if ($inCurrent -and $line -match '^\s+type:\s*(.+?)\s*$') {
                $currentType = $Matches[1].Trim('''', '"')
            }
            if ($inCurrent -and $line -match '^\s+name:\s*(.+?)\s*$') {
                $currentName = $Matches[1].Trim('''', '"')
                if ($currentName -eq 'null') {
                    $currentName = ''
                }
            }
        }
    } catch {
        Write-Log "profiles.yaml read failed: $($_.Exception.Message)"
    }

    try {
        $verge = Get-Content -LiteralPath $vergePath -Raw -Encoding UTF8 -ErrorAction Stop
        $tunEnabled = ($verge -match '(?m)^\s*enable_tun_mode:\s*true\s*$')
    } catch {
        Write-Log "verge.yaml read failed: $($_.Exception.Message)"
    }

    $ui = Get-Process -Name 'clash-verge' -ErrorAction SilentlyContinue
    $core = Get-Process -Name 'verge-mihomo' -ErrorAction SilentlyContinue

    return [pscustomobject]@{
        CurrentUid = $currentUid
        CurrentName = $currentName
        CurrentType = $currentType
        TunEnabled = [bool]$tunEnabled
        ClashRunning = [bool]($ui -and $core)
    }
}

function Test-Server {
    $bindAddress = Get-PhysicalBindAddress
    $sshExe = (Get-Command ssh.exe -ErrorAction Stop).Source
    $arguments = @(
        '-F', $settings.sshConfig,
        '-o', 'BatchMode=yes',
        '-o', 'ConnectTimeout=8',
        '-o', 'ServerAliveInterval=10',
        '-o', 'ServerAliveCountMax=1'
    )
    if ($bindAddress) {
        $arguments = @('-b', $bindAddress) + $arguments
    }
    $remoteCommand = if ($settings.healthcheckCommand) { $settings.healthcheckCommand } else { './healthcheck.sh' }
    $stdoutPath = Join-Path $RuntimeDir 'server-check.stdout.log'
    $stderrPath = Join-Path $RuntimeDir 'server-check.stderr.log'
    Remove-Item -LiteralPath $stdoutPath, $stderrPath -Force -ErrorAction SilentlyContinue
    $serverProcess = $null
    try {
        $serverProcess = Start-Process -FilePath $sshExe -ArgumentList ($arguments + @($settings.sshHost, $remoteCommand)) -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
        $finished = $serverProcess.WaitForExit(12000)
        if (-not $finished) {
            Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
            return [pscustomobject]@{
                Reachable = $false
                ProxyPid = 'timeout'
                ProxyPort = $false
                Uptime = 'unknown'
                Raw = 'server check timed out after 12 seconds'
            }
        }
        $exitCode = $serverProcess.ExitCode
        $stdout = if (Test-Path -LiteralPath $stdoutPath) { Get-Content -LiteralPath $stdoutPath -Raw -Encoding UTF8 } else { '' }
        $stderr = if (Test-Path -LiteralPath $stderrPath) { Get-Content -LiteralPath $stderrPath -Raw -Encoding UTF8 } else { '' }
        $text = (($stdout + "`n" + $stderr).Trim())
    } catch {
        if ($serverProcess -and -not $serverProcess.HasExited) {
            Stop-Process -Id $serverProcess.Id -Force -ErrorAction SilentlyContinue
        }
        return [pscustomobject]@{
            Reachable = $false
            ProxyPid = 'error'
            ProxyPort = $false
            Uptime = 'unknown'
            Raw = $_.Exception.Message
        }
    }
    $serverPid = 'unknown'
    $serverPort = $false
    $uptime = 'unknown'
    if ($text -match 'proxy_pid=(\S+)') { $serverPid = $Matches[1] }
    if ($text -match 'proxy_port=(\d)') { $serverPort = ($Matches[1] -eq '1') }
    if ($text -match 'up ([^\r\n]+)') { $uptime = $Matches[1].Trim() }
    return [pscustomobject]@{
        Reachable = (($exitCode -eq 0) -or ($text -match 'proxy_port=\d'))
        ProxyPid = $serverPid
        ProxyPort = [bool]$serverPort
        Uptime = $uptime
        Raw = $text.Trim()
    }
}

function Test-Egress {
    if (-not (Get-LocalListener)) {
        return [pscustomobject]@{ Ok = $false; Ip = ''; Error = 'local listener missing' }
    }
    $curl = (Get-Command curl.exe -ErrorAction Stop).Source
    $oldErrorAction = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = & $curl '--socks5-hostname' "127.0.0.1:$($settings.localPort)" '-sS' '--max-time' '8' 'https://ifconfig.me' 2>$null
        $exitCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $oldErrorAction
    }
    $text = (($output | Out-String).Trim())
    if ($exitCode -ne 0) {
        return [pscustomobject]@{ Ok = $false; Ip = ''; Error = "curl exit $exitCode" }
    }
    return [pscustomobject]@{ Ok = $true; Ip = $text; Error = '' }
}

function Write-State {
    param(
        [object]$Clash,
        [object]$Server,
        [object]$Egress,
        [bool]$ShouldRun,
        [string]$LocalStatus,
        [string]$Message
    )
    $listener = Get-LocalListener
    $tunnelPids = @(Get-TunnelPids)
    $health = 'standby'
    if ($ShouldRun) {
        $health = 'healthy'
        if (-not $listener) {
            $health = 'local_error'
        } elseif (-not $Server.Reachable) {
            $health = 'server_error'
        } elseif (-not $Server.ProxyPort) {
            $health = 'server_error'
        } elseif (-not $Egress.Ok) {
            $health = 'network_error'
        } elseif ($Egress.Ip -ne $settings.expectedEgressIp) {
            $health = 'network_error'
        }
        if ($health -eq 'server_error' -and -not $Server.Reachable) {
            $Message = '本地隧道正常，但服务器 SSH 不可达'
        } elseif ($health -eq 'server_error' -and -not $Server.ProxyPort) {
            $Message = '服务器可达，但代理 1080 未监听'
        } elseif ($health -eq 'network_error') {
            $Message = '本地和服务器正常，但出口测试失败'
        } elseif ($health -eq 'healthy') {
            $Message = '本地、服务器和出口均正常'
        }
    }

    $state = [ordered]@{
        updated = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        watchdogPid = $PID
        clashRunning = [bool]$Clash.ClashRunning
        currentProfile = $Clash.CurrentName
        currentProfileUid = $Clash.CurrentUid
        tunEnabled = [bool]$Clash.TunEnabled
        shouldRun = $ShouldRun
        tunnelPids = $tunnelPids
        localPort = $settings.localPort
        localPortListening = [bool]$listener
        localPortOwner = if ($listener) { [int]$listener.OwningProcess } else { $null }
        serverReachable = [bool]$Server.Reachable
        serverProxyPid = $Server.ProxyPid
        serverPortListening = [bool]$Server.ProxyPort
        serverUptime = $Server.Uptime
        serverRaw = $Server.Raw
        egressOk = [bool]$Egress.Ok
        egressIp = $Egress.Ip
        egressError = $Egress.Error
        localStatus = $LocalStatus
        health = $health
        message = $Message
    }
    $json = $state | ConvertTo-Json -Depth 5
    Set-Content -LiteralPath $StatePath -Value $json -Encoding UTF8
    $js = 'window.__AZURE_STATE__ = ' + ($state | ConvertTo-Json -Depth 5 -Compress) + ';'
    Set-Content -LiteralPath $StateJsPath -Value $js -Encoding UTF8
    return $state
}

Set-Content -LiteralPath $WatchdogPidPath -Value $PID -Encoding ASCII
Write-Log "watchdog started pid=$PID"

$lastServer = [pscustomobject]@{ Reachable = $false; ProxyPid = 'unknown'; ProxyPort = $false; Uptime = 'unknown'; Raw = '' }
$lastEgress = [pscustomobject]@{ Ok = $false; Ip = ''; Error = 'not checked' }
$lastServerCheck = [datetime]::MinValue
$lastLoggedStatus = ''

try {
    while ($true) {
        $clash = Get-ClashState
        $isAzure = ($clash.CurrentUid -eq $settings.azureProfileUid) -or ($clash.CurrentName -eq $settings.azureProfileName) -or ($clash.CurrentName -like 'Azure*')
        $shouldRun = ([bool]$clash.ClashRunning -and [bool]$clash.TunEnabled -and $isAzure)
        if ($ForceAzure) {
            $shouldRun = $true
        }
        if ($ForceStop) {
            $shouldRun = $false
        }

        $localStatus = 'stopped'
        $message = '隧道未运行'
        if (-not $shouldRun) {
            $listenerAfterStop = Stop-Tunnel
            if ($listenerAfterStop) {
                $localStatus = 'port_foreign'
                $message = "隧道已停止，但端口 $($settings.localPort) 被其他进程占用"
            } elseif (-not $clash.ClashRunning) {
                $localStatus = 'clash_stopped'
                $message = 'Clash 未运行，隧道保持关闭'
            } elseif (-not $clash.TunEnabled) {
                $localStatus = 'standby'
                $message = 'TUN 已关闭，隧道待命'
            } elseif (-not $isAzure) {
                $localStatus = 'standby'
                $message = "当前配置 $($clash.CurrentName)，隧道待命"
            } else {
                $localStatus = 'standby'
                $message = '隧道待命'
            }
        } else {
            $started = Start-Tunnel
            $listener = Get-LocalListener
            if ($started -and $listener) {
                $localStatus = 'running'
                $message = '本地隧道运行中'
            } else {
                $localStatus = 'local_error'
                $message = "本地隧道启动失败，检查端口 $($settings.localPort) 和 SSH 日志"
            }
        }

        $now = Get-Date
        if (($now - $lastServerCheck).TotalSeconds -ge $settings.serverCheckIntervalSeconds -or $Once) {
            try {
                $lastServer = Test-Server
            } catch {
                $lastServer = [pscustomobject]@{ Reachable = $false; ProxyPid = 'error'; ProxyPort = $false; Uptime = 'unknown'; Raw = $_.Exception.Message }
            }
            $lastServerCheck = $now
        }

        if ($localStatus -eq 'running') {
            $lastEgress = Test-Egress
        } else {
            $lastEgress = [pscustomobject]@{ Ok = $false; Ip = ''; Error = 'tunnel not running' }
        }

        $state = Write-State -Clash $clash -Server $lastServer -Egress $lastEgress -ShouldRun $shouldRun -LocalStatus $localStatus -Message $message
        if ($state.health -ne $lastLoggedStatus) {
            Write-Log "state=$($state.health) local=$localStatus server=$($lastServer.Reachable)/$($lastServer.ProxyPort) egress=$($lastEgress.Ip)"
            $lastLoggedStatus = $state.health
        }
        if ($Once) {
            break
        }
        Start-Sleep -Seconds $settings.checkIntervalSeconds
    }
} finally {
    Remove-Item -LiteralPath $WatchdogPidPath -Force -ErrorAction SilentlyContinue
    if (-not $Once) {
        Stop-Tunnel | Out-Null
        Write-Log 'watchdog stopped'
    }
    if ($hasMutex) {
        $mutex.ReleaseMutex()
    }
    $mutex.Dispose()
}
