# 第 6 步（可选）：Azure 官方用量面板

## 目标

让 Clash 订阅卡片显示 Azure 官方出站流量，并带有刷新按钮和进度条。

## 原理

Clash Verge 的远程订阅卡片会读取响应头：

```text
subscription-userinfo: upload=...; download=...; total=...; expire=...
```

本地服务查询 Azure Cost Management，再返回这个头。

## 前提

- 能在 Azure 创建应用注册，或已有可用的应用注册。
- 能给应用分配订阅级 `Cost Management Reader`（中文门户显示为“成本管理读取器”）。
- 不能把客户端密码写进 YAML 或仓库。

## 应用注册

入口：

```text
https://entra.microsoft.com
```

路径：

```text
应用程序 → 应用注册 → 新注册
```

建议：

- 单租户
- 不填重定向 URI
- 创建后记录 Client ID 和 Tenant ID
- 在“证书和密码”创建客户端密码，立即保存“值”

## 分配权限

Azure 门户 → 订阅 → `<SUBSCRIPTION_NAME>` → 访问控制 (IAM) → 添加 → 添加角色分配：

- `成本管理读取器`（Cost Management Reader）
- 可选：`读者`（Reader）

成员选择应用名称。分配范围必须是订阅，不是资源组。

## 保存密码

在 Windows 运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\store-secret.ps1
```

输入隐藏，保存为 DPAPI 加密文件。不要把密码发到聊天。

## 配置

复制：

```text
scripts/templates/config.example.json
```

为 `config.json`，填入 Tenant ID、Client ID、Subscription ID。
如果计划任务使用的 `python` 不是安装了 `requests` 的那个，请把 `pythonExe`
填成正确 `python.exe` 的绝对路径。

## 启动服务

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\windows\start-service.ps1
```

测试：

```powershell
Invoke-WebRequest http://127.0.0.1:18090/azure.yaml -UseBasicParsing
```

检查响应头：

```text
subscription-userinfo
```

## 添加 Clash 卡片

在 Clash Verge 中新建远程配置：

```text
URL: http://127.0.0.1:18090/azure.yaml
```

卡片会显示用量和刷新按钮。

## 100 GB 与 150 GB

- 官方带宽页：前 100 GB/月出站免费。
- 学生门户的免费服务卡片可能显示不同额度，以实际账单/门户为准。
- 150 GB 是本项目示例的自设上限，不是官方免费额度。
- 面板只统计出站流量，不包含公网 IP 费用。

## 限流与缓存

Cost Management 可能返回 429。服务会：

- 缓存最近一次成功结果
- 15 分钟内不重复请求
- 429 时继续显示旧数据

这不是实时网卡流量，官方账单本身也有延迟。

## CHECKPOINT

确认：

1. 应用能获取 Token。
2. Cost Management 查询返回 200。
3. 本地服务返回 `subscription-userinfo`。
4. Clash 卡片显示用量。
5. 没有把 Secret 写入仓库或 YAML。

## 运行时文件位置

`usage-service.py` 默认读取同目录的 `config.json`、`client_secret.secure`、`azure.yaml`、`azure-rule.yaml`。
模板在 `scripts/templates/`，复制到 `scripts/windows/` 后再启动。
