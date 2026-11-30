# Windows 运行目录

`usage-service.py` 和 `start-service.ps1` 默认读取同目录文件。建议把运行时文件放在：

```text
scripts/windows/
  config.json
  client_secret.secure
  azure.yaml
  azure-rule.yaml
```

## 准备

```powershell
Copy-Item ..\templates\config.example.json config.json
Copy-Item ..\templates\profile-azure.example.yaml azure.yaml
```

编辑 `config.json`，填入占位符对应值。

如果计划任务找不到正确的 Python，或服务启动后立刻退出，请把 `pythonExe`
填成已安装 `requests` 的 `python.exe` 绝对路径。启动脚本会先检查
`import requests`，不通过时直接报错。

规则模式生成后，把生成的 `azure-rule.yaml` 放到本目录。

## 密码

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\store-secret.ps1
```

## 启动

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\start-service.ps1
```

## 验证

```powershell
Invoke-WebRequest http://127.0.0.1:18090/azure.yaml -UseBasicParsing
Invoke-WebRequest http://127.0.0.1:18090/azure-rule.yaml -UseBasicParsing
```

检查两个响应都有 `subscription-userinfo` 头。
