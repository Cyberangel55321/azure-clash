# 第 7 步（可选）：规则模式克隆

## 目标

复制你现有订阅的规则和组结构，把代理出口统一映射到 Azure-JP，并保留 Antigravity 第 4 位。

## 前提

- 已有一份你自己的订阅 YAML。
- 已安装 Python 3.10+ 与 PyYAML。
- 该 YAML 不进入仓库。

## 生成

```bash
python scripts/windows/build-azure-rule.py \
  --source "<YOUR_PROVIDER_PROFILE>.yaml" \
  --output "<REPO_ROOT>/azure-rule.yaml"
```

## 映射原则

- 组名、组顺序、规则总数保持不变。
- 所有需要代理的组改为 `Azure-JP`。
- Bilibili、微软、苹果保留 `DIRECT` 优先。
- `🎯 全球直连` 只保留 `DIRECT`。
- `⛔ Reject` 只保留 `REJECT`。
- `Antigravity` 插入到索引 3，即第 4 位。

## 校验

```bash
verge-mihomo -t -f azure-rule.yaml -d "<CLASH_DATA_DIR>"
```

预期：

```text
configuration file ... test is successful
```

## 导入

在 Clash Verge 新建远程配置，指向本地用量服务的规则端点：

```text
http://127.0.0.1:18090/azure-rule.yaml
```

## 未匹配流量

Clash 规则模式不是“只有明确写代理的才走代理”。检查最后两条：

```text
GEOIP,CN,🎯 全球直连
MATCH,🐟 漏网之鱼
```

如果 `🐟 漏网之鱼` 的第一项是 `Azure-JP`，未匹配的非中国流量会走 Azure；中国 IP 走直连。

## CHECKPOINT

确认：

1. 组数量 = 原组数 + 1。
2. 规则数量 = 原规则数 + Antigravity 规则数。
3. Antigravity 索引为 3。
4. 没有残留原机场节点引用。
5. 直连组和 Reject 组语义正确。
