# ImageViewer — 极简 macOS 看图软件

一个用 SwiftUI + AppKit 写的原生 macOS 看图工具。**单一可执行文件**，无任何第三方依赖。

## 功能

- 在 Finder 双击图片即可启动本应用打开（首次需要绑定一次"打开方式"）
- 左侧自动展示当前图片所在目录下的所有图片缩略图
- 点击任意缩略图，右侧切换为对应大图
- 右侧大图支持：
  - 双击 → 在"适应窗口"和"实际尺寸"之间切换
  - `+` / `-` → 放大 / 缩小
  - `0` → 适应窗口
  - `1` → 100% 实际尺寸
  - `Cmd / Option + 滚轮` → 鼠标缩放
  - 触控板 pinch 手势 → 缩放
  - 拖动 → 平移
  - `←` / `→` → 上一张 / 下一张

支持图片格式：jpg / jpeg / png / heic / heif / gif / tif / tiff / bmp / webp / ico

## 构建

需要 macOS 13+ 与 Xcode Command Line Tools（系统自带 `swiftc` 即可）。

```bash
cd image-viewer
./build.sh
```

构建产物：`image-viewer/ImageViewer.app`

## 安装并设为图片默认打开方式

```bash
# 1. 安装到 /Applications
cp -R ImageViewer.app /Applications/

# 2. 在 Finder 中右键任意图片 → 显示简介 (Cmd+I) → 「打开方式」
#    选 ImageViewer → 点「全部更改…」即可让所有同类型图片都默认用本应用打开
```

绑定完成后，在 Finder 双击图片就会启动 ImageViewer，并自动展示该目录下所有图片。

## 目录结构

```
image-viewer/
├── Info.plist                       # 应用信息 + 文件类型关联（声明为 Viewer）
├── build.sh                         # 一键构建脚本
├── README.md
└── Sources/ImageViewer/
    ├── main.swift                   # 应用入口
    ├── AppDelegate.swift            # 处理 Finder 双击、菜单、全局快捷键
    ├── ImageModel.swift             # 目录扫描 + 缩略图缓存
    ├── ContentView.swift            # 主界面（左侧缩略图栏 + 右侧大图区）
    └── ZoomableImageView.swift      # 大图视图（NSScrollView 缩放/平移）
```

## 卸载

```bash
rm -rf /Applications/ImageViewer.app
# 清理 LaunchServices 残留绑定
/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister \
    -kill -r -domain local -domain system -domain user
```
