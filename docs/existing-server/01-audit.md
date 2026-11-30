# 已有服务器：只读审计

## 命令

```bash
whoami
uname -srm
cat /etc/os-release
nproc
free -h
df -h /
command -v python3
python3 --version
ss -ltn
sudo -n true >/dev/null 2>&1 && echo sudo=nopass || echo sudo=password
```

## 判断

- 架构：x86_64 或 aarch64
- Python：>= 3.8，建议 3.10+
- 1080/1081 是否已被占用
- 磁盘和内存是否足够
- 是否已有代理服务

## 安全

- 只读审计阶段不要改系统配置。
- 不要为了测试关闭防火墙。
- 不要把现有 SSH 端口暴露给所有人。

## CHECKPOINT

向用户确认：

1. 服务器用途是否允许新增一个本地 SOCKS 服务？
2. 是否接受使用 `<INSTALL_DIR>`？
3. 是否需要开机自启？
