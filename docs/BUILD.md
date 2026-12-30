# 构建与测试

在仓库根目录运行。构建只依赖 Python 3.10 及以上版本的标准库，网页按钮测试使用 Node.js 18 或更高版本。测试使用隔离的模拟命令，无需飞书和滴答凭据。

```sh
python -X utf8 tools/build.py
python -X utf8 -m unittest discover -s tests -v
node tests/guide.cjs
```

如系统的 Python 3 命令为 `python3`，替换上面的 `python`。输出在 `dist/`，包含通用 ZIP、单独的 `Start.html`、两个文件的 `SHA256SUMS.txt`。

| 平台 | 在上面构建完成后运行 | 依赖 |
| --- | --- | --- |
| Windows | `powershell.exe -NoProfile -File tests/windows/smoke.ps1` | Windows PowerShell、.NET 和 CMD |
| macOS | `bash tests/macos/smoke.sh` | Bash、unzip、cmp |

使用专用子进程运行测试，无需管理员权限。测试文件写入被忽略的 `build/` 或系统临时目录。两个脚本验证检查模式、首次安装、重复运行、保留旧版和自定义文件、传给模拟 Codex 的配置内容。Git Bash 的结果只能证明脚本路径，不代替 macOS 真机。

## 维护规则

以 `skills/feishu-dida-weekly/SKILL.md` 为准。构建从该文件提取升级与补权限章节，和 `docs/新手指南.txt` 一起嵌入网页，避免维护几套相互冲突的提示。修改版本时同步修改 `VERSION`、技能标题、指南和变更记录。

Windows 和 Mac 的运行入口需要支持云端会话的 Codex 客户端。若没有可直接运行的命令，则使用网页向导。Windows 包内的 PowerShell 与中文文本使用带 BOM 的 UTF-8。Mac 入口使用 LF，ZIP 中保留可执行位。

打包前后检查文件清单，解压并验证校验值，发布后重新下载核对。请勿加入环境变量文件、登录信息、真实数据或旧版测试目录。
