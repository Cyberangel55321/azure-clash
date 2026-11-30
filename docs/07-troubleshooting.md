# 常见问题与排错

## SSH 在 Clash TUN 开启后超时

现象：

```text
Connection timed out during banner exchange
```

原因：SSH 被 TUN 捕获，源地址变成虚拟网卡。

处理：

- SSH 加 `-b <PHYSICAL_BIND_IP>`；
- 或在 Clash 中给服务器 IP 加 `DIRECT`；
- 不要关闭 TUN 后忘记恢复。

## 本地 1081 被占用

```powershell
Get-NetTCPConnection -LocalPort 1081 -State Listen
```

只终止命令行匹配你 SSH 转发目标的进程，不要盲目杀所有 `ssh.exe`。

## Clash 配置切换不生效

检查：

```text
profiles.yaml → current:
```

以及运行时配置是否包含预期节点。Clash Verge UI 点击可能不生效，可用脚本切换并重启。

## 用量面板不刷新

- 检查本地服务是否运行；
- 请求 `http://127.0.0.1:18090/azure.yaml`；
- 检查响应头 `subscription-userinfo`；
- 检查 Cost Management 是否 429；
- 15 分钟内是缓存，不会重复请求。

## 18090 没有监听 / 服务启动后立刻退出

检查：

```text
logs/stderr.log
```

如果看到：

```text
ModuleNotFoundError: No module named 'requests'
```

说明计划任务选到了另一个 Python。把 `config.json` 的 `pythonExe` 改成
已安装 `requests` 的 `python.exe` 绝对路径，然后重新启动服务。

`start-service.ps1` 现在会在启动前检查 `import requests`，失败时直接报错，
不会静默留下一个坏服务。

## PowerShell 禁止运行脚本

优先用：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File <SCRIPT>
```

或使用内联命令，不要全局改成 Unrestricted。

## MobaXterm 空闲断开

- 开启 SSH keepalive；
- 服务器端设置 `ClientAliveInterval`；
- 关闭 Windows 睡眠和网卡节能；
- 不要把“单次模式”当作长期服务。

## 公网 IP 费用

- Standard 静态公网 IP 通常按小时收费；
- 即使 VM 停止并解除分配，静态 IP 仍可能收费；
- 删除不用的公网 IP 才能停止计费；
- 成本分析里的公网 IP 条目是 IP 费用，不是流量费；未使用的 IP 应及时删除。

## 抖音走哪个出口

检查规则中是否存在更早的匹配：

```text
snssdk.com
tiktokd.net
tiktokd.org
```

这些域名可能先命中 TikTok 组，而 TikTok 组第一项是代理节点。  
`douyin.com`、`douyinpic.com`、`douyinvod.com` 等通常走直连。
