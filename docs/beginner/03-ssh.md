# 第 3 步：SSH 登录

## 下载私钥

创建 VM 时下载的私钥只保存一次。建议放在仓库外：

```text
<SSH_KEY>
```

## Windows 权限

OpenSSH 会拒绝权限过宽的私钥。只保留当前用户、SYSTEM 和管理员：

```powershell
icacls "<SSH_KEY>" /inheritance:r
icacls "<SSH_KEY>" /grant:r "$env:USERNAME:(R)"
```

如果仍然提示 `bad permissions`，检查是否还有 `Authenticated Users` 或 `Users` 条目。

## 登录

```powershell
ssh -i "<SSH_KEY>" <SERVER_USER>@<SERVER_IP>
```

首次连接会提示保存主机指纹，确认 IP 正确后接受。

## 创建工作目录

```bash
mkdir -p <INSTALL_DIR>
chmod 700 <INSTALL_DIR>
cd <INSTALL_DIR>
pwd
```

## CHECKPOINT

确认：

1. `whoami` 是 `<SERVER_USER>`
2. `uname -m` 是 x86_64 或 aarch64
3. 当前目录是 `<INSTALL_DIR>`
4. 不需要 sudo 就能写入该目录

如果 SSH 失败，先排查网络、密钥权限和 22 端口，不要继续部署。
