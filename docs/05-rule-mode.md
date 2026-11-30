# 规则模式：从订阅生成 Azure 规则

## 目标

保留订阅的规则和组结构，把所有需要代理的出口映射到你的中转节点。

## 输入

- 你自己的订阅 YAML
- 一个中转节点名，例如 `Azure-JP`
- 可选的 Antigravity 规则

## 生成逻辑

1. 读取订阅 YAML。
2. 保留 `rules` 的顺序。
3. 保留代理组名称、类型和顺序。
4. 把代理组的 `proxies` 映射到中转节点。
5. 插入 Antigravity 到索引 3（第 4 位）。
6. 在规则最前面加入 Antigravity 规则。
7. 用 `verge-mihomo -t` 校验。

## 组映射建议

| 组类型 | 建议 |
|---|---|
| 默认代理组 | `[RELAY_NODE, DIRECT]` |
| 自动选择 / 故障转移 | `[RELAY_NODE]` |
| Bilibili / 微软 / 苹果 | `[DIRECT, RELAY_NODE]` |
| 全球直连 | `[DIRECT]` |
| Reject | `[REJECT]` |
| Antigravity | `[RELAY_NODE]` |

## Antigravity

- 组名：`Antigravity`
- 位置：索引 3
- 规则：放在规则列表最前面，保证优先匹配
- 去重：如果规则已存在，不要重复添加

## 未匹配流量

检查最后两条规则：

```text
GEOIP,CN,🎯 全球直连
MATCH,🐟 漏网之鱼
```

- 中国 IP：直连
- 非中国 IP 且未匹配：进入 `🐟 漏网之鱼`
- 如果该组第一项是中转节点，则未匹配国外流量也会走代理

## 直连应用

Clash 主要按域名/IP 匹配，不是按“软件”整体匹配。少数 `PROCESS-NAME` 规则除外。  
一个软件访问国内 CDN 和国外 API 时，可能分别走直连和代理。

## 校验

```bash
python scripts/windows/build-azure-rule.py --source <SOURCE> --output <OUTPUT>
verge-mihomo -t -f <OUTPUT> -d <CLASH_DATA_DIR>
```

## 安全

- 不要把生成的完整规则文件提交到公开仓库。
- 不要把订阅 URL、节点名、Token 放进示例。
