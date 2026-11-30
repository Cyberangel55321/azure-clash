# 可选：watchdog 自动启停

## 什么时候需要

- 你希望 Clash 切到某个配置时自动启动本地 SSH 隧道。
- 切回日常配置时自动停止隧道并释放端口。

普通用户手动启动 `ssh -N -L ...` 即可，不需要 watchdog。

## 文件

```text
scripts/windows/watchdog.ps1
scripts/windows/launch-watchdog-hidden.vbs
scripts/templates/watchdog.example.json
```

## 配置

复制模板为 `config/watchdog.json`，填写：

- `azureProfileName`：需要自动启动隧道的配置名，例如 `Azure`
- `azureProfileUid`：该配置的 UID
- `clashDataDir`：Clash Verge 数据目录
- `sshConfig`：SSH 配置文件
- `sshHost`：SSH Host 别名
- `healthcheckCommand`：服务器上的健康检查命令
- `expectedEgressIp`：预期出口 IP

## 启动

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\watchdog.ps1
```

隐藏启动：

```text
wscript.exe //B "<REPO_ROOT>\scripts\windows\launch-watchdog-hidden.vbs"
```

## 计划任务

建议：

- 登录时启动
- 每 5 分钟检查一次
- 任务动作使用 `wscript.exe //B`，避免控制台闪窗

## 安全

- 只终止命令行匹配你 SSH 转发目标的进程。
- 端口被其他程序占用时不要强杀。
- 不要对 `0.0.0.0` 做转发。
- 不要把真实 IP、用户名、路径写进公开配置。
