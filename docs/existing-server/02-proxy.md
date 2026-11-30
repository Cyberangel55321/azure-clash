# 已有服务器：部署中转

## 上传

把 `scripts/server/` 下的文件上传到：

```text
<INSTALL_DIR>/
```

## 权限与启动

```bash
cd <INSTALL_DIR>
chmod 700 *.py *.sh
./start-persistent.sh
./healthcheck.sh
```

## 验证

```bash
pgrep -af socks5_proxy.py
ss -ltn | grep ':1080 '
curl --socks5-hostname 127.0.0.1:1080 -sS https://ifconfig.me
```

## 注意

- 只监听 `127.0.0.1`。
- 不要开放 1080 到公网。
- 服务器重启后需要重新启动，或自行配置 systemd。
