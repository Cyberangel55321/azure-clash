# 第 4 步：部署服务器 SOCKS5 中转

## 文件

上传：

```text
scripts/server/socks5_proxy.py
scripts/server/start-once.sh
scripts/server/start-persistent.sh
scripts/server/stop-proxy.sh
scripts/server/healthcheck.sh
```

到：

```text
<INSTALL_DIR>/
```

## 权限

```bash
chmod 700 <INSTALL_DIR>/*.py <INSTALL_DIR>/*.sh
```

## 启动长期模式

```bash
cd <INSTALL_DIR>
./start-persistent.sh
```

应该看到：

```text
Persistent proxy started ... on 127.0.0.1:1080
```

## 健康检查

```bash
./healthcheck.sh
```

预期包含：

```text
proxy_port=1
```

## 安全要求

- 只监听 `127.0.0.1:1080`
- 不要改 `--host 0.0.0.0`
- 不要在 Azure NSG 开放 1080
- 不要把 SOCKS5 直接暴露到公网

## 可选：开机自启

可以用 `systemd` 或 `tmux`。教程默认使用 `start-persistent.sh` 的 `nohup` 方式；服务器重启后需要重新执行。

## CHECKPOINT

确认：

1. `pgrep -af socks5_proxy.py` 有进程
2. `ss -ltn` 显示 `127.0.0.1:1080`
3. 服务器内 `curl --socks5-hostname 127.0.0.1:1080 https://ifconfig.me` 返回服务器出口 IP
