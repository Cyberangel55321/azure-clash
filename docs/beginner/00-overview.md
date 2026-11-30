# 路线 A：从零搭建总览

## 顺序

1. 注册/确认 Azure for Students
2. 创建 Ubuntu 虚拟机
3. 配置 SSH 和防火墙
4. 部署服务器 SOCKS5 中转
5. 本地建立 SSH 隧道
6. 导入 Clash 订阅
7. 验证出口
8. 可选：Azure 官方用量面板
9. 可选：规则克隆 + Antigravity 第 4 位
10. 可选：watchdog 和快捷方式

## CHECKPOINT

每一步完成后先验证，再进入下一步。不要一次性执行所有命令。

## 建议的命名

在教程中统一使用占位符；实际执行时由用户决定：

```text
<INSTALL_DIR>   服务器安装目录，例如 ~/azure-clash
<PROFILE_NAME>  Clash 配置名称，例如 Azure
<SERVER_USER>   SSH 用户名
<SERVER_IP>     服务器公网 IP
<SSH_KEY>       SSH 私钥路径
```

不要在教程或仓库中写入真实值。
