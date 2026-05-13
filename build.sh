#!/bin/bash
# 构建 ImageViewer.app —— 一个轻量级 macOS 看图软件
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="ImageViewer"
APP_DIR="$APP_NAME.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "==> 清理旧产物"
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

echo "==> 拷贝 Info.plist"
cp Info.plist "$CONTENTS_DIR/Info.plist"

# 检测架构 —— 默认构建当前架构。可设环境变量 UNIVERSAL=1 构建通用二进制。
ARCH="$(uname -m)"
echo "==> 编译 Swift (target: $ARCH)"

SOURCES=( Sources/ImageViewer/*.swift )

if [[ "${UNIVERSAL:-0}" == "1" ]]; then
    echo "    构建通用二进制 (arm64 + x86_64)"
    swiftc -O -target arm64-apple-macos13 \
        -framework AppKit -framework SwiftUI \
        "${SOURCES[@]}" \
        -o "$MACOS_DIR/${APP_NAME}-arm64"
    swiftc -O -target x86_64-apple-macos13 \
        -framework AppKit -framework SwiftUI \
        "${SOURCES[@]}" \
        -o "$MACOS_DIR/${APP_NAME}-x86"
    lipo -create \
        "$MACOS_DIR/${APP_NAME}-arm64" \
        "$MACOS_DIR/${APP_NAME}-x86" \
        -output "$MACOS_DIR/$APP_NAME"
    rm -f "$MACOS_DIR/${APP_NAME}-arm64" "$MACOS_DIR/${APP_NAME}-x86"
else
    swiftc -O \
        -framework AppKit -framework SwiftUI \
        "${SOURCES[@]}" \
        -o "$MACOS_DIR/$APP_NAME"
fi

chmod +x "$MACOS_DIR/$APP_NAME"

# 临时签名 —— 让 macOS 同意运行未公证应用（仅本机生效）
echo "==> 临时签名 (ad-hoc)"
codesign --force --deep --sign - "$APP_DIR" >/dev/null

# 让 LaunchServices 重新识别 (Finder「打开方式」就能看到本应用)
echo "==> 注册到 LaunchServices"
/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister \
    -f "$APP_DIR" >/dev/null 2>&1 || true

echo ""
echo "构建完成: $(pwd)/$APP_DIR"
echo ""
echo "下一步:"
echo "  1) 双击运行:  open \"$APP_DIR\""
echo "  2) 安装到 /Applications:  cp -R \"$APP_DIR\" /Applications/"
echo "  3) 将本应用设为图片默认打开方式:"
echo "       Finder 中右键任意图片 -> 显示简介 -> 打开方式 -> 选 ImageViewer -> 全部更改"
