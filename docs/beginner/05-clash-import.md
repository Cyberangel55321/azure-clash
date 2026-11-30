# 第 5 步：导入 Clash Verge

## 安装

从 Clash Verge 官方发布页下载稳定版并安装。首次打开后确认内核已启动。

## 导入机场订阅

1. 打开“订阅 / Profiles”。
2. 点击“新建 / New”。
3. 选择“远程 / Remote”。
4. 粘贴你自己的机场订阅 URL。
5. 保存并点击该配置卡片，使其成为当前配置。

> 不要把订阅 URL 写进仓库、截图或聊天。

## 建立本地 SSH 隧道

Windows PowerShell：

```powershell
ssh -N -L 127.0.0.1:1081:127.0.0.1:1080 -F "<SSH_CONFIG>" <SSH_HOST_ALIAS>
```

或直接：

```powershell
ssh -N -L 127.0.0.1:1081:127.0.0.1:1080 -i "<SSH_KEY>" <SERVER_USER>@<SERVER_IP>
```

隧道窗口会停住，这是正常的。关闭窗口后代理失效。

## 导入 Azure 配置

1. 准备 `scripts/templates/profile-azure.example.yaml`，把 `Azure-JP` 指向 `127.0.0.1:1081`。
2. 在 Clash Verge 中导入为本地配置或远程配置。
3. 启用 TUN 模式或系统代理。
4. 访问：

```text
https://ipinfo.io
```

应显示服务器出口 IP，而不是本地运营商 IP。

## TUN 接管 SSH 的问题

如果 Clash TUN 开启后 SSH 报：

```text
Connection timed out during banner exchange
```

说明 SSH 被 TUN 捕获。解决方式：

- 给 SSH 命令加 `-b <物理网卡地址>`，绕过 TUN；或
- 在 Clash 规则里给服务器 IP 加 `DIRECT`。

不要为了 SSH 把服务器 SOCKS 端口暴露到公网。

## 浏览器设置

- 优先使用 TUN 或系统代理。
- Firefox/Chrome 不要同时手动填 `127.0.0.1:1081`，否则会绕过 Clash 规则。
- 如果使用独立 Chrome 快捷方式，记得移除 `--proxy-server`。

## CHECKPOINT

确认：

1. Clash 显示配置已激活。
2. 本地 `1081` 在监听。
3. `https://ipinfo.io` 显示服务器 IP。
4. Clash 的“连接”页能看到实际规则链。
