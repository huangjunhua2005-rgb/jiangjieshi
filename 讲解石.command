#!/bin/bash
# 一键启动截图讲解小组件（首次会自动编译）
# 自安装：把同文件夹的源码和图片复制到固定位置（发给别人也能用）
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/ai-team/study-widget"
[ -f "$SCRIPT_DIR/main.swift" ] && cp "$SCRIPT_DIR/main.swift" "$HOME/ai-team/study-widget/main.swift"
[ -f "$SCRIPT_DIR/chiang.png" ] && cp "$SCRIPT_DIR/chiang.png" "$HOME/ai-team/study-widget/chiang.png"
SRC="$HOME/ai-team/study-widget/main.swift"
APP="$HOME/Applications/讲解石.app"
BIN="$APP/Contents/MacOS/JiangJieShi"
AVATAR="$HOME/ai-team/study-widget/chiang.png"
# 给桌面启动文件换兔子图标
if [ -f "$AVATAR" ]; then
  swift - "$AVATAR" "$SCRIPT_DIR/讲解石.command" <<'SWIFT' 2>/dev/null
import Cocoa
let args = CommandLine.arguments
if let img = NSImage(contentsOfFile: args[1]) {
    NSWorkspace.shared.setIcon(img, forFile: args[2], options: [])
}
SWIFT
fi
if [ ! -x "$BIN" ] || [ "$SRC" -nt "$BIN" ]; then
  mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
  swiftc -O "$SRC" -o "$BIN" || { echo "编译失败，可能需要先装 Xcode 命令行工具"; read -p "按回车关闭"; exit 1; }
  # 生成兔子 .icns 图标
  if [ -f "$AVATAR" ]; then
    ICONSET="$(mktemp -d)/chiang.iconset"; mkdir -p "$ICONSET"
    for s in 16 32 64 128 256 512; do
      sips -z $s $s "$AVATAR" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null 2>&1
      d=$((s*2)); sips -z $d $d "$AVATAR" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null 2>&1
    done
    iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/chiang.icns" 2>/dev/null
  fi
  cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>讲解石</string>
<key>CFBundleIdentifier</key><string>local.jiangjieshi</string>
<key>CFBundleExecutable</key><string>JiangJieShi</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>CFBundleIconFile</key><string>chiang</string>
</dict></plist>
PLIST
fi
open "$APP"
echo "小组件已启动：屏幕右边的讲解石，点它截图"
sleep 1
