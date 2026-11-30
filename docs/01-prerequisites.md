# 前置条件

## 通用

- 能登录 Azure 门户的账号
- Windows 10/11（本教程以 Windows + Clash Verge 为例）
- 一个 SSH 客户端：Windows 自带 OpenSSH 或 MobaXterm
- Python 3.10+（仅本地用量服务需要）
- Clash Verge（建议使用官方稳定版；本教程按 2.x 界面编写）

## Azure 路线

- 符合 Azure for Students 资格
- 能创建虚拟机、公共 IP、网络安全组
- 建议区域：日本东部、香港或离你较近的区域
- 建议规格：`Standard_B1s`、`Standard_B2pts_v2` 或 `Standard_B2ats_v2`

## 已有服务器路线

- Ubuntu 22.04/24.04，x64 或 ARM64
- 可用 SSH
- 普通用户可写自己的工作目录
- 能运行 `python3`

## 版本说明

不同 Clash Verge 版本的中文标签可能略有差异。找不到按钮时，优先使用页面搜索框搜索：

```text
订阅
代理
规则
TUN
```

## CHECKPOINT

在继续前向用户确认：

1. 是新建 Azure 服务器，还是已有服务器？
2. Windows 还是 macOS/Linux 客户端？
3. 服务器是 x64 还是 ARM64？
4. 是否已有可用的机场订阅？
