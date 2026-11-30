# 安全与隐私

## 不要公开

- Azure 订阅 ID、租户 ID、客户端 ID
- 客户端密码
- SSH 私钥
- 服务器 IP、用户名
- 订阅 URL、Token、节点名
- `known_hosts`
- 日志、PID、缓存

## Azure 最小权限

- `Cost Management Reader`：读取成本/用量
- `Reader`：可选，读取资源元数据
- 不要授予 Contributor / Owner
- 不要把应用注册密码写进配置文件

## 服务器

- SOCKS5 只绑定 `127.0.0.1`
- 不开放 1080 到公网
- 使用独立 SSH 密钥
- 定期更新系统
- 不把 SSH 私钥上传到服务器

## Windows

- 客户端密码用 DPAPI 保存
- 计划任务使用最小权限
- 不要把密码放在命令行参数里
- 不要把完整 `profiles.yaml` 提交到 Git

## 泄漏处理

如果密码曾经出现在聊天、截图或 Git 历史：

1. 立即在 Azure 删除该客户端密码。
2. 创建新密码。
3. 用 DPAPI 重新保存。
4. 检查日志和 Git 历史。
5. 必要时轮换 SSH 密钥和订阅 Token。
