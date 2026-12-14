# SpeakFlow iOS 原生安装包自动云端构建工程（免 Mac / 免 Xcode）

本工程无需本地 Mac 或付费开发者账号，上传到你自己的 GitHub 仓库即可自动编译生成原生 `SpeakFlow-iOS-Unsigned.ipa`：

1. 登录 GitHub 新建一个仓库（Public 免费无限构建时长），点击页面上的 **uploading an existing file**。
2. 将本压缩包解压后的 **`.github` 文件夹、`SpeakFlow` 文件夹、`project.yml`** 一起拖入网页上传框，点击底部绿色 **Commit changes**。
3. 点击仓库顶部的 **Actions** 标签页，等待约 2～3 分钟任务变绿钩后，点进去在最下方 **Artifacts** 栏点击 **`SpeakFlow-iOS-IPA`** 即可下载编译好的 `.ipa` 文件。
4. 在 Windows 电脑安装免费的 **Sideloadly**（https://sideloadly.io）或 **爱思助手 → 工具箱 → IPA 签名**，用 USB 数据线连接 iPhone，拖入 `SpeakFlow-iOS-Unsigned.ipa` 并输入你的普通免费 Apple ID 即可一键签名装入 iPhone 桌面（首次打开需在 iPhone「设置 → 通用 → VPN与设备管理」中信任你的 Apple ID，iOS 16+ 需在「设置 → 隐私与安全性 → 开发者模式」开启开关）。
