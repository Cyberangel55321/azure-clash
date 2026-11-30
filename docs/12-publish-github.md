# 发布到 GitHub 检查清单

## 发布前

- [ ] 运行 `python -m pytest -q`
- [ ] 运行 `python -m py_compile` 检查所有 Python 文件
- [ ] 运行 PowerShell 语法检查
- [ ] 运行 `rg` 脱敏扫描
- [ ] 确认没有 `client_secret.secure`、`*.pem`、`known_hosts`
- [ ] 确认没有 `profiles.yaml` 或完整订阅 YAML
- [ ] 确认没有真实 IP、邮箱、UUID、Token
- [ ] 确认没有第三方机场的完整规则/节点
- [ ] 确认截图已脱敏，或只用 Mermaid 图
- [ ] 确认 README 的两条路线可读

## Git 初始化

```bash
git init
git add .
git commit -m "Initial open-source release"
```

## 创建远程仓库

在 GitHub 新建空仓库，不要勾选自动生成 README/License。

```bash
git remote add origin <YOUR_GITHUB_REPO_URL>
git branch -M main
git push -u origin main
```

## 发布后

- 检查 GitHub 的 Secret Scanning 告警
- 检查 Actions（如果启用）是否暴露日志
- 不要在 Issue 中粘贴真实订阅或密钥
- 修改安全策略或发现泄漏时，立即轮换凭据

## 许可证

本项目默认 MIT。发布前确认你拥有代码和文档的发布权，并且没有复制第三方机场的受限制内容。
