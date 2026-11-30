# 已有服务器：导入 Clash

## SSH 隧道

```powershell
ssh -N -L 127.0.0.1:1081:127.0.0.1:1080 -i "<SSH_KEY>" <SERVER_USER>@<SERVER_IP>
```

如果 Clash TUN 已开启且 SSH 超时，给 SSH 加：

```powershell
-b <PHYSICAL_BIND_IP>
```

或在 Clash 中给 `<SERVER_IP>` 加 `DIRECT` 规则。

## Clash

1. 导入日常订阅。
2. 新建 Azure 本地/远程配置，代理指向 `127.0.0.1:1081`。
3. 开启 TUN 或系统代理。
4. 访问 `https://ipinfo.io` 验证。

## 可选

- 用量面板：`docs/06-usage-panel.md`
- 规则克隆：`docs/05-rule-mode.md`
