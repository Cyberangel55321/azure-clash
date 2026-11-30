# 架构与数据流

## 目标

把一台 Azure 学生服务器作为中转出口，通过本机 SSH 隧道接入 Clash Verge。浏览器和客户端不直接连接服务器端口，只连接本机回环地址。

## 数据流

```mermaid
flowchart LR
  A[浏览器 / 客户端] --> B[Clash Verge TUN 或系统代理]
  B --> C[规则匹配]
  C -->|DIRECT| D[本地网络]
  C -->|代理组| E[127.0.0.1:1081]
  E --> F[SSH 隧道]
  F --> G[服务器 127.0.0.1:1080]
  G --> H[互联网]

  I[Clash 订阅卡片] --> J[本地用量服务]
  J --> K[Azure Cost Management]
  K --> L[subscription-userinfo]
  L --> I
```

## 安全边界

- 服务器 SOCKS5 只监听 `127.0.0.1:1080`，不监听 `0.0.0.0`。
- 本地 SSH 隧道只监听 `127.0.0.1:1081`。
- 不开放服务器的 SOCKS 端口到公网。
- SSH 私钥不进入仓库，不通过聊天发送。
- Azure 客户端密码用 Windows DPAPI 保存，不写入 YAML。
- 所有真实 ID、IP、邮箱、路径在文档中使用占位符。

## 模块关系

```mermaid
flowchart TB
  Server[服务器中转] --> Tunnel[SSH 本地隧道]
  Tunnel --> Clash[Clash 规则模式]
  Clash --> Panel[用量面板]
  Panel --> Azure[Azure Cost Management]
  Clash --> Watchdog[watchdog 自动启停]
  Watchdog --> Tunnel
```

## 两条路线

- **从零搭建**：创建 Azure VM，部署服务器中转，再导入 Clash。
- **已有服务器**：跳过 Azure 创建，只做只读审计、部署脚本、导入 Clash。
