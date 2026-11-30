# azure-clash

一个从零搭建 Azure 学生服务器、部署 SOCKS5 中转、导入 Clash Verge、配置规则分流和官方用量面板的开源教程与脚本集合。

仓库地址：

```text
https://github.com/Cyberangel55321/azure-clash
```

> 项目已发布到 GitHub。修改或再发布前请先阅读 `SECURITY.md` 和 `docs/09-redaction.md`。
> 仓库中不包含任何真实订阅链接、节点、账号、密钥、服务器 IP 或 Azure 资源 ID。

## 直接发给 AI 的部署提示词

把下面整段复制给 AI。你只需要确认“保存到哪个本地目录”和后续部署选择，不需要手动下载仓库；AI 会自己 clone 或下载 ZIP。建议先让 AI 只读审计并给出计划，确认后再执行。

~~~text
你是一个严谨的部署助手。请基于下面这个公开仓库，帮助我从零搭建或把已有服务器接入 Clash Verge。

仓库地址：https://github.com/Cyberangel55321/azure-clash
默认分支：main
Git clone 地址：https://github.com/Cyberangel55321/azure-clash.git

【最高优先级规则】
1. 不要让我手动下载仓库。你负责自动获取仓库，我只需要确认本地保存目录。
2. 先只问我一个问题：希望把仓库保存到哪个本地目录？例如 <LOCAL_REPO_DIR>。
3. 不要写入系统目录、用户主目录根、Program Files、Windows 目录或其他敏感位置。
4. 先不要执行任何写操作。先完整阅读：
   - README.md
   - AGENTS.md
   - docs/00-architecture.md
   - docs/01-prerequisites.md
   - docs/08-security.md
   - docs/09-redaction.md
   - 路线 A：docs/beginner/00-overview.md 到 08-verify.md
   - 路线 B：docs/existing-server/00-overview.md 到 04-optional.md
   - 可选模块：docs/05-rule-mode.md、docs/06-usage-panel.md、docs/11-optional-watchdog.md
5. 不要打印、提交或让用户粘贴任何 Secret、SSH 私钥、订阅 URL、Token、Cookie。
6. 不要公开服务器 SOCKS 端口；服务器代理只能监听 127.0.0.1:1080，本地隧道只能监听 127.0.0.1:1081。
7. 所有新增文件只能写入 <LOCAL_REPO_DIR> 或用户明确指定的服务器目录，不要修改系统级配置或现有业务。
8. 修改 Clash、profiles.yaml、Script.js、防火墙、计划任务、服务器服务之前，必须先备份并说明影响。
9. 不要声称成功，除非你看到了命令输出或验证结果。
10. 信息不足时停下来提问，不要猜。

【我的选择】
- 路线：<ROUTE，A=从零搭建，B=已有服务器>
- 仓库本地保存目录：<LOCAL_REPO_DIR>
- 客户端系统：<WINDOWS_VERSION>
- 服务器系统与架构：<SERVER_OS，Ubuntu 22.04/24.04；x64 或 ARM64>
- 服务器公网 IP：<SERVER_IP>
- SSH 用户：<SERVER_USER>
- SSH 私钥路径：<SSH_KEY>
- 安装目录：<INSTALL_DIR>
- 机场订阅 YAML：<PROVIDER_YAML，可选>
- Clash 配置名：<PROFILE_NAME>
- 代理节点名：<RELAY_NODE，例如 Azure-JP>
- 代理方式：<TUN 或 系统代理>
- 用量面板：<启用/不启用>
- 面板总量：<100 GB 官方免费额度 / 150 GB 自设上限>
- 规则克隆：<启用/不启用>
- Antigravity 第 4 位：<启用/不启用>
- watchdog：<启用/不启用>
- 是否保留现有配置：<是/否>

【工作流程】
阶段 -1：自动获取仓库
- 只向用户确认一次本地保存目录：<LOCAL_REPO_DIR>。
- 如果系统有 git，执行：
  git clone --depth 1 https://github.com/Cyberangel55321/azure-clash.git "<LOCAL_REPO_DIR>"
- 如果没有 git，用 PowerShell 下载：
  https://github.com/Cyberangel55321/azure-clash/archive/refs/heads/main.zip
  解压到 <LOCAL_REPO_DIR>，把解压后的 azure-clash-main 目录作为仓库根目录。
- 如果 <LOCAL_REPO_DIR> 已存在，不要覆盖；先询问用户是更新还是换目录。
- 验证 <LOCAL_REPO_DIR>/README.md 和 <LOCAL_REPO_DIR>/AGENTS.md 存在。
- 如果网络失败，报告错误并询问是否使用代理/镜像；不要假装下载成功。
- 后续所有读取和写入都基于 <LOCAL_REPO_DIR>。

阶段 0：只读审计
- 进入 <LOCAL_REPO_DIR>。
- 判断路线 A 还是 B。
- 检查系统、架构、Python、端口、磁盘、现有 Clash/代理配置。
- 输出你理解的架构、缺失信息、分阶段计划和风险。
- 等我确认后再进入阶段 1。

阶段 1：服务器中转
- 路线 A：按 docs/beginner 创建或配置 Azure VM。
- 路线 B：跳过 Azure 创建，只部署 scripts/server。
- 只监听 127.0.0.1:1080。
- 运行 healthcheck，验证服务器内 curl 能通过 SOCKS 出网。

阶段 2：本地 SSH 隧道 + Clash
- 建立 127.0.0.1:1081 -> 服务器 127.0.0.1:1080。
- 导入或创建 Clash 配置。
- 如果 TUN 导致 SSH banner timeout，使用物理网卡绑定或给服务器 IP 加 DIRECT。
- 验证 ipinfo.io 显示服务器出口 IP。

阶段 3：可选用量面板
- 只有用户启用时执行。
- 指导创建最小权限应用，只分配 Cost Management Reader。
- 客户端密码用 DPAPI 保存，不进入仓库。
- 验证 /azure.yaml 返回 subscription-userinfo，卡片能刷新。
- 同时解释 100 GB 官方免费额度和 150 GB 自设上限，不混为一谈。

阶段 4：可选规则克隆
- 只有用户提供自己的订阅 YAML 时执行。
- 不把机场原始规则、节点、URL 写入仓库。
- 复制组名、顺序和规则；代理组映射到用户的中转节点。
- Antigravity 放在索引 3（第 4 位），规则去重并置顶。
- 直连组保持 DIRECT 优先，Reject 保持 REJECT。
- 用 verge-mihomo -t 校验，并说明未匹配流量会进入最后的 MATCH 组。

阶段 5：可选 watchdog 和快捷方式
- 只有用户需要自动启停时执行。
- 只终止命令行匹配目标 SSH 转发的进程。
- 端口被其他程序占用时不要强杀。
- 计划任务使用隐藏启动，避免控制台闪窗。

阶段 6：最终验证
- 服务器 1080 只监听回环地址。
- 本地 1081 只监听回环地址。
- Clash 配置校验通过。
- 出口 IP 与服务器一致。
- Google、Antigravity、YouTube 按预期访问。
- 原有日常订阅配置仍可切换。
- 面板刷新正常，或明确说明缓存/429 限制。
- 运行脱敏扫描，确认没有真实 IP、邮箱、UUID、Token、私钥和用户路径。

【每次执行前请输出】
1. 这一步要做什么。
2. 会修改哪些文件或系统设置。
3. 风险和回滚方式。
4. 需要我确认的问题。
5. 执行后的验证命令。

【你的第一条回复】
只输出：
1. 你对当前仓库和两条路线的理解。
2. 你需要我补充的信息。
3. 按阶段拆分的计划。
4. 主要风险。
不要执行任何写操作。
~~~

## 两条路线

| 路线 | 适合谁 | 入口 |
|---|---|---|
| A. 从零搭建 | 还没有 Azure 服务器 | `docs/beginner/00-overview.md` |
| B. 已有服务器 | 已有 VPS，只想导入 Clash | `docs/existing-server/00-overview.md` |

## 这套方案包含什么

- Azure for Students 服务器创建与 SSH
- 仅监听回环地址的 Python SOCKS5 中转
- 单次模式、长期模式、停止脚本
- Windows 本地 SSH 隧道
- Clash Verge 配置导入
- TUN 模式下 SSH 被接管的问题处理
- Azure 官方流量面板（可选）
- 机场订阅规则克隆生成器（可选）
- Antigravity 专用组，固定第 4 位（可选）
- watchdog 自动启停（可选）
- 计划任务、隐藏启动、日志与排错

## 架构

```mermaid
flowchart LR
  App[浏览器 / 客户端] --> TUN[Clash Verge TUN]
  TUN --> Rules[规则匹配]
  Rules -->|代理组| Local[本机 127.0.0.1:1081]
  Local --> SSH[SSH 隧道]
  SSH --> Server[Azure 服务器 127.0.0.1:1080]
  Server --> Internet[互联网]

  Clash[Clash 订阅卡片] --> Usage[本地用量服务]
  Usage --> Cost[Azure Cost Management]
  Cost --> Header[subscription-userinfo]
  Header --> Clash
```

## 模块

### 核心模块

- 服务器 SOCKS5 中转
- 本地 SSH 隧道
- Clash 基础导入
- 基础验证与排错

### 可选模块

- Azure 官方用量面板
- 机场订阅规则克隆
- Antigravity 第 4 位
- Windows watchdog
- 登录自启与隐藏任务
- 桌面切换快捷方式

## 目录

```text
azure-clash/
  README.md
  README.en.md
  AGENTS.md
  LICENSE
  SECURITY.md
  CONTRIBUTING.md
  .gitignore
  docs/
  scripts/
  assets/
  tests/
  examples/
```

## 重要说明

- 本项目不包含任何第三方机场的订阅 URL、Token、节点名称或完整规则集。
- `build-azure-rule.py` 只处理你自己本地的订阅 YAML。
- Azure 学生免费额度、价格和区域可用性会变化，以微软官方页面为准。
- 不要把真实 `client_secret`、SSH 私钥、`known_hosts` 或 `profiles.yaml` 提交到 Git。

## 许可

MIT，见 `LICENSE`。
