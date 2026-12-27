# 制作 macOS 通用安装镜像

本页供维护者使用。普通用户直接下载 DMG，按[安装说明](../README.md#安装)操作即可。

## 本地验证

在仓库根目录运行。需要 macOS、支持 arm64 和 x86_64 目标的 macOS SDK、Swift 编译器、Python 3 和打包工具。Python 依赖只用于设置镜像窗口、图标位置和「应用程序」快捷方式，应用本身只用系统框架。

```bash
python3 -m venv .build/package-env
.build/package-env/bin/python -m pip install -r Packaging/requirements.txt
bash build.sh --dmg
```

脚本在独立的 `.build/package.XXXXXXXX/` 目录生成带 `preview` 后缀的 DMG 和 `SHA256SUMS`。每次都会构建两个架构，运行本机测试，挂载只读镜像，将应用复制到临时位置，检查两个可执行文件、扩展、签名完整性和许可文件。没有安装或注册扩展的步骤。

临时签名不能证明开发者身份。测试包没有 Apple 公证，系统的分发评估可能会拒绝它。发布测试包时应在下载页明确说明这一点。

## Developer ID 分发

准备可用的 **Developer ID Application** 证书及其私钥，在钥匙串中配置好 `notarytool` 凭据。将 `DEVELOPER_ID_APPLICATION` 设为签名身份的完整名称，将 `NOTARY_PROFILE` 设为钥匙串配置名称。请勿把密钥、密码或凭据文件放入仓库。

```bash
bash build.sh --notarize
```

这条命令会给扩展和主应用开启强化运行时并加时间戳，签名 DMG，将镜像上传至 Apple，等待公证、附加票据并验证，最后执行系统分发评估。失败会中断，不会自动改用临时签名。两种模式都不会向 GitHub 上传文件。

## 发布前试用

- 从下载目录打开镜像，拖到「应用程序」，推出镜像，再打开安装后的应用。测试版核对系统提示，正式版确认公证票据。
- 在没有旧版的 Mac 上检查扩展开关，分别验证打开前、启用后和返回应用时的状态。检查深色和浅色外观。
- 在可写的本地文件夹空白处右键两次，确认有且仅有一个「新建 Markdown 文档」，文件名依次为 `未命名.md` 和 `未命名 2.md`。检查两个文件均为空白，原文件不变。
- 右键单个文件夹图标确认文件建在里面。检查回车改名和双击沿用原编辑器。
- 在 Apple 芯片和 Intel 真机上分别检查运行效果。两种架构均可编译只代表二进制包含所需代码。

参考 [Apple 的 Mac 软件打包指引](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution)和[公证指引](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)。
