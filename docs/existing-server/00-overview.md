# 路线 B：已有服务器，只导入 Clash

## 适用

已经有一台可 SSH 的 Ubuntu 服务器，不想重新创建 Azure VM。

## 顺序

1. 只读审计服务器
2. 部署 SOCKS5 中转
3. 建立本地 SSH 隧道
4. 导入 Clash
5. 验证出口
6. 可选：用量面板
7. 可选：规则克隆

## 不做的事

- 不重装系统
- 不修改现有业务
- 不开放新的公网端口
- 不覆盖现有 Clash 配置

## 入口

```text
docs/existing-server/01-audit.md
```
