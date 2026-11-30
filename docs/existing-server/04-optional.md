# 已有服务器：可选模块

## 用量面板

需要 Azure 应用注册和 `Cost Management Reader`。如果服务器不是 Azure，仍然可以用 Azure 订阅做面板，但面板只统计 Azure 出站，不代表这台服务器的流量。

## 规则克隆

`build-azure-rule.py` 只依赖你本地的订阅 YAML。生成后把代理组映射到你的服务器节点名，并按需修改 `Azure-JP`。

## watchdog

只有当你希望根据 Clash 配置自动启停本地 SSH 隧道时才需要。普通用户手动启动隧道即可。
