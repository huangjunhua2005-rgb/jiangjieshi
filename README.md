# 讲解石 JiangJieShi

一个会动的头像截图浮窗，钉在屏幕上。看网课听不懂时，点一下它框选截图，
再把截图发给你的 AI 让它一步一步讲解。

> 本工具只负责截图浮窗，**讲解需要你自有 AI**（把截图发到你的 AI 聊天里，说「讲解」即可）。

支持 **macOS** 和 **Windows** 双平台。

## 功能

- **会动的浮窗**：46px 圆形头像，闲置时呼吸缩放 + 上下浮动 + 绿色光圈脉冲，
  鼠标悬停放大抖动，按下缩小，截图成功边框闪橙弹跳
- **短按截图**：短按（0.4 秒内松手）进入框选，拖动选区域，Esc 取消；
  截图自动存档并复制到剪贴板，可直接粘贴到聊天窗口
- **长按移动**：长按 0.4 秒头像放大、边框变橙，进入移动模式，拖动落位并记住位置；
  没长按直接拖拖不动，防误拖
- **右键退出**（Windows 版右键菜单还可打开截图文件夹）
- **截图只保留 1 小时**，超时自动删除，不占硬盘
- 小巧不碍事，始终置顶

## macOS 版

在 `mac/` 目录：

1. 下载 `mac/讲解石.command` 和 `mac/main.swift`，放在同一文件夹
2. 双击 `讲解石.command`，首次运行自动编译并打开浮窗
   （需要 Xcode 命令行工具，没有的话终端运行 `xcode-select --install`）
3. 若被 Gatekeeper 拦截：弹窗点「完成」不要点废纸篓，终端运行
   `chmod +x 讲解石.command && xattr -dr com.apple.quarantine 讲解石.command` 后再双击；
   或到系统设置 → 隐私与安全性 → 点「仍要打开」
4. 截图存到 `~/ai-team/study-shots/`

头像图片内嵌在启动脚本里，首次运行自动还原，仓库不放二进制文件。

## Windows 版

在 `windows/` 目录：

1. 先装 Python 3.9 以上：https://www.python.org/downloads/
   （安装时勾选 "Add python.exe to PATH"；tkinter 随 Python 自带）
2. 双击 `windows/启动讲解石.bat`，首次运行自动安装 Pillow 库（需联网），
   之后双击即可启动。源码 `jiangjieshi.pyw` 单文件，头像 base64 内嵌
3. 截图存到「图片\jiangjieshi-shots」，位置记在 `%APPDATA%\JiangJieShi\position.json`
4. 开机自启：Win+R 输入 `shell:startup`，把 bat 的快捷方式放进去

详见 `windows/使用说明.txt`。

## 仓库结构

```
mac/
  main.swift        macOS 版源码（Swift + Cocoa）
  讲解石.command     macOS 一键启动（自编译、图标内嵌）
windows/
  jiangjieshi.pyw   Windows 版源码（Python + tkinter + Pillow，头像内嵌）
  启动讲解石.bat     Windows 一键启动（自动装 Pillow）
  使用说明.txt       Windows 使用说明
LICENSE             MIT
```

## 说明

- Windows 版已做高分屏 DPI 适配与多显示器框选；如遇截图错位，请反馈缩放比例
- 两个版本功能对齐：动画、短按截图、长按移动、右键退出、1 小时自动清理

## License

MIT
