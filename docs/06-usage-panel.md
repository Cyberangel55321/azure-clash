# 用量面板：Azure Cost Management

## 目标

在 Clash 订阅卡片上显示 Azure 官方出站流量。

## 数据链路

```mermaid
flowchart LR
  A[Clash 卡片] --> B[本地 HTTP 服务]
  B --> C[Azure AD Token]
  C --> D[Cost Management API]
  D --> B
  B --> E[subscription-userinfo]
  E --> A
```

## 指标

- `MeterCategory = Bandwidth`
- `Meter` 包含 `Data Transfer Out`
- 排除 `Inter-Region` / `Intra Continent`
- 单位 `GB`

## 响应头

```text
subscription-userinfo: upload=0; download=<bytes>; total=<bytes>; expire=<epoch>
```

`upload=0` 是为了让进度条只表示出站流量，避免上传和下载相加。

## 100 GB 与 150 GB

- 官方带宽页：前 100 GB/月出站免费。
- 学生门户的免费服务卡片可能显示 15 GB 或其他数字。
- 150 GB 是自设上限，不是官方免费额度。
- 面板只统计流量，不包含公网 IP 费用。

## 费用示例

按 100 GB 免费、亚洲出站 0.12 美元/GB：

| 月流量 | 计费流量 | 月费 | 12 个月 |
|---|---:|---:|---:|
| 150 GB | 50 GB | 6 美元 | 72 美元 |
| 169.4 GB | 69.4 GB | 8.33 美元 | 100 美元 |

公网 IP 可能额外收费。不要把“150 GB”误认为“刚好花完 100 美元”。

## 限流

Cost Management 可能返回 429。建议：

- 缓存 15 分钟
- 429 时返回旧缓存
- 不要把刷新按钮做成每次强制请求

## 安全

- 客户端密码使用 DPAPI
- 应用只分配 `Cost Management Reader`
- 不要把 Token 写入日志
