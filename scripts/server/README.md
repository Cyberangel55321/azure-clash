# 服务器脚本

## 文件

```text
socks5_proxy.py
start-once.sh
start-persistent.sh
stop-proxy.sh
healthcheck.sh
```

## 部署

把整个目录上传到服务器：

```text
<INSTALL_DIR>/
```

## 权限

```bash
chmod 700 *.py *.sh
```

## 长期启动

```bash
./start-persistent.sh
./healthcheck.sh
```

## 停止

```bash
./stop-proxy.sh
```

## 安全

- 只监听 `127.0.0.1:1080`
- 不要开放 1080 到公网
- 不要使用 `0.0.0.0` 绑定
