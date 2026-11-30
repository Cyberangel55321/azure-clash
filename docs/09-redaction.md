# 脱敏与发布检查

## 占位符

统一使用：

```text
<SERVER_IP>
<SERVER_USER>
<SSH_KEY>
<TENANT_ID>
<CLIENT_ID>
<SUBSCRIPTION_ID>
<PROVIDER_NAME>
<PROFILE_NAME>
<REPO_ROOT>
<INSTALL_DIR>
<CLASH_DATA_DIR>
```

## 禁止出现的模式

- IPv4 / IPv6 地址
- 邮箱
- UUID
- `token=`、`secret=`、`password=`
- `BEGIN OPENSSH PRIVATE KEY`
- `C:\Users\...`
- `/home/<real-user>/...`
- 真实域名/节点名（如果会暴露服务商）

## 发布前扫描

```powershell
rg -n -S "C:\\Users|/home/|token=|secret=|password=|BEGIN OPENSSH PRIVATE KEY" . -g '!docs/09-redaction.md'
rg -n -S "\b\d{1,3}(\.\d{1,3}){3}\b" .
rg -n -S "[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}" .
rg -n -S "[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}" .
```

## 截图

优先使用 Mermaid 图或脱敏截图。  
截图必须遮挡：

- 邮箱/账号
- 订阅 ID/租户 ID
- 服务器 IP
- 资源名称
- 费用数字
- 浏览器地址栏 Token
