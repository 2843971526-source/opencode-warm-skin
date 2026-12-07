# OpenCode 暖白墨线皮肤

为 OpenCode Desktop 加上暖白主题、墨线聊天气泡、背景粒子与点击涟漪，以及带归档动作的对话侧栏。左下角黑洞按钮可查看本机 Magpie 额度和当前会话的 OpenCode 用量。

[下载 Windows 安装包](https://github.com/2843971526-source/opencode-warm-skin/archive/refs/heads/main.zip)

## 安装

1. 安装原版 [OpenCode Desktop 1.19.6](https://github.com/anomalyco/opencode/releases/tag/v1.19.6)，并退出客户端。
2. 下载并解压上面的 ZIP，双击 **install.cmd**。若未找到默认安装位置，安装器会请你选择安装目录中 resources 文件夹里的 app.asar。
3. 打开 OpenCode，按 **Ctrl+,**，在「通用 → 外观 → 主题」中选择带 **Obsidian Prism** 的暖白主题。

适用于与安装器校验值匹配的 Windows OpenCode Desktop 1.19.6。安装器使用 Windows 自带的 PowerShell。OpenCode 升级可能移除这些界面改动。

## 恢复原版

退出 OpenCode，双击 **restore.cmd**。安装器会用安装时保存的原版备份恢复客户端，并检查版本，避免覆盖后续更新。

## 功能入口

- 「对话」侧栏中可置顶、归档或恢复。删除入口位于「设置 → 通用 → 会话管理」。
- Magpie 用户可通过左下角按钮查看额度。额度读取使用本机 127.0.0.1:3425 的 Magpie 服务。
- patch.json 存放可读的界面补丁。安装时以本机原版为基础，仅替换客户端 ASAR；ZIP 无需打包客户端、登录信息或聊天记录。

这是独立的社区定制。上游 OpenCode 的许可见 [LICENSE-OpenCode](LICENSE-OpenCode)，源自 Obsidian Prism 的部分及其改作按 [GPL v3](LICENSE-Obsidian-Prism) 分发。相关源码见 patch.json 及 [Obsidian Prism v1.0.8](https://github.com/RMvdesi/obsidian-prism/tree/v1.0.8)。

## 可选的主管提示词

[查看主管调度与验收提示词](docs/manager-prompt.md)。适用于已配置 `manager` 和 `writer`、`analyst`、`coder`、`media`、`muse` 子代理的 OpenCode。可将内容合并到 `~/.config/opencode/AGENTS.md`。皮肤安装器不写入代理规则。
