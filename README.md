# Finder New Markdown

在 macOS 访达的本地文件夹里右键，选择 **新建 Markdown 文档**。扩展会创建一个空白的 `未命名.md`，并在访达中选中它。按回车可改名，双击可用默认编辑器打开。

A small macOS Finder extension for creating an empty Markdown file in the current folder. It adds one Chinese menu item and leaves your default editor unchanged.

## 怎么用

| 操作 | 结果 |
| --- | --- |
| 右键点文件夹窗口的空白处 | 在当前目录创建文档 |
| 右键点单个文件夹图标 | 在该文件夹内创建文档 |
| 目录里已有同名文件 | 依次尝试 `未命名 2.md`、`未命名 3.md`，保留原文件 |

只添加一个菜单项。创建时不会自动打开编辑器、插入模板或弹出命名框。

## 在 Mac 上安装

构建目标为 macOS 14 及以上。需要 Xcode 或含 Swift 编译器与 FinderSync 框架的 macOS 命令行工具。项目使用系统框架，无需下载第三方依赖或配置开发者账号。

下载并解压本仓库的源码，在终端进入包含 `build.sh` 的目录，然后运行

```bash
bash build.sh --install
```

脚本在本机编译、做临时签名，将应用放入 `~/Applications/新建 Markdown 文档.app`，并尝试注册和启用访达扩展。遇到同名应用会停止，不覆盖已有安装。安装过程不要求管理员权限，也不会强制重启访达。

如果没看到菜单，双击刚安装的应用检查扩展状态，按提示打开系统设置并启用「新建 Markdown 文档」。再进入一个可写的本地文件夹，在空白处右键。[Apple 的扩展设置说明](https://support.apple.com/zh-sg/guide/mac-help/mtusr003/mac)

**仅构建或测试**时可选用以下命令，它们不会运行安装流程。

```bash
bash build.sh --test  # 临时构建、检查签名并运行测试
bash build.sh         # 将应用构建到 .build 下的独立目录
```

## 用 Obsidian 打开

扩展沿用 macOS 的文件关联。想让所有 Markdown 文件都通过 Obsidian 打开，可在访达里选中一个 `.md` 文件，按 ⌘I 打开「显示简介」，在「打开方式」中选择 Obsidian，点击「全部更改」。这会影响此类文件的默认打开方式。[Apple 的文件关联说明](https://support.apple.com/zh-sg/guide/mac-help/mh35597/27/mac/27)

这是独立的 macOS 扩展。无需在 Obsidian 中安装任何插件。新建的文档留在目标目录，在仓库外打开它不会自动将其移入笔记库。[Obsidian 的外部文件说明](https://obsidian.md/help/manage-notes)

## 限制与权限

- 面向普通可写的本地文件夹。实测某些 iCloud 云盘目录没有收到访达菜单请求，云盘、文件提供商管理的目录和桌面背景不保证显示此项。在 Obsidian 仓库里也可使用其文件列表自带的「新建笔记」。
- 访达扩展在沙盒中运行。点击菜单后，它会在自己的临时目录写入一次性请求，内容是目标目录路径。配套应用按当前用户权限处理请求，拒绝过期或重复使用的请求，创建文件后退出。写入受保护的目录时，macOS 可能询问是否允许访问该位置。
- 文件采用排他创建，遇到同名文件会换名重试。项目没有联网、分析统计、开机启动项或自更新功能。
- 这是供本机构建的源码项目，未提供经过 Apple 公证的安装包。自动测试覆盖文件创建、冲突、并发和请求校验。要验证访达界面，请安装后在空目录连续创建两次，再右键子文件夹核对文件位置。

## 停用或卸载

在系统设置中关闭此访达扩展即可停用。卸载时再将 `~/Applications/新建 Markdown 文档.app` 移至废纸篓。已创建的文档和默认打开方式会保留。

## 来源与许可

本项目新增代码与文档采用 [MIT + NO CLAUDE（MITNC-1.0）](LICENSE)。这份许可对 Anthropic 等指定主体有限制。第三方原有内容继续遵循各自的 MIT 许可，详见[第三方声明](THIRD_PARTY_NOTICES.md)。

基于 Chris S 的 [nyldn/finder.md](https://github.com/nyldn/finder.md/tree/a60ce7a9928151cf91d9bd66dd72eaa89c635b10) 精简，构建方式参考 Eli Samuel Sanchez 的 [finder-new-text-file](https://github.com/elisamuel40/finder-new-text-file)。本项目保留了一个创建动作，重写了文件创建和请求传递逻辑。与 Obsidian 官方无隶属关系。

<!-- hackdion-sponsor:start -->

---

<a name="sponsor"></a>

## ☕ 支持作者 · Sponsor

如果这个项目帮到了你，欢迎请我喝杯咖啡。谢谢你的支持！

<p align="center">
  <a href="https://paypal.me/hackdion"><strong>💙 Support via PayPal</strong></a>
</p>

<p align="center">
  <img src="https://raw.githubusercontent.com/hackdion/github-open-source-suite/refs/heads/main/docs/sponsor/wechat.png" alt="微信支付 · WeChat Pay" width="260">
  <img src="https://raw.githubusercontent.com/hackdion/github-open-source-suite/refs/heads/main/docs/sponsor/alipay.png" alt="支付宝 · Alipay" width="235">
</p>

<p align="center">
  <a href="https://github.com/hackdion/github-open-source-suite/blob/main/docs/sponsor/wechat.png">微信支付 · WeChat Pay</a>
  &nbsp; · &nbsp;
  <a href="https://github.com/hackdion/github-open-source-suite/blob/main/docs/sponsor/alipay.png">支付宝 · Alipay</a>
</p>

<!-- hackdion-sponsor:end -->
