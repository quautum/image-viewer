import SwiftUI
import AppKit

/// SwiftUI 包装：用 NSScrollView + NSImageView 实现高性能缩放/平移
struct ZoomableImageView: NSViewRepresentable {
    let url: URL

    func makeNSView(context: Context) -> ZoomScrollView {
        let view = ZoomScrollView()
        view.loadImage(url: url)
        return view
    }

    func updateNSView(_ nsView: ZoomScrollView, context: Context) {
        nsView.loadImage(url: url)
    }
}

final class ZoomScrollView: NSScrollView {

    private let imageView = NSImageView()
    private var currentURL: URL?
    private var hasFitted: Bool = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.underPageBackgroundColor.cgColor

        hasVerticalScroller = true
        hasHorizontalScroller = true
        autohidesScrollers = true
        allowsMagnification = true
        minMagnification = 0.02
        maxMagnification = 40.0
        usesPredominantAxisScrolling = false
        verticalScrollElasticity = .allowed
        horizontalScrollElasticity = .allowed
        backgroundColor = .underPageBackgroundColor
        drawsBackground = true

        imageView.imageScaling = .scaleNone
        imageView.imageAlignment = .alignCenter
        imageView.frame = bounds
        imageView.autoresizingMask = []

        let container = FlippedContainerView()
        container.addSubview(imageView)
        documentView = container
    }

    // MARK: - 加载

    func loadImage(url: URL) {
        if currentURL == url { return }
        currentURL = url
        hasFitted = false

        // 后台解码，避免主线程卡顿
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let image = NSImage(contentsOf: url)
            image?.cacheMode = .never

            DispatchQueue.main.async {
                guard let self = self, self.currentURL == url else { return }
                self.imageView.image = image

                let size = image?.size ?? NSSize(width: 1, height: 1)
                self.imageView.frame = NSRect(origin: .zero, size: size)
                (self.documentView)?.frame = NSRect(origin: .zero, size: size)
                self.documentView?.setFrameSize(size)

                self.magnification = 1.0
                self.fitToWindow(animated: false)
            }
        }
    }

    // MARK: - 缩放 / 适应

    func fitToWindow(animated: Bool) {
        guard let image = imageView.image else { return }
        let imgSize = image.size
        let visible = self.bounds.size
        guard imgSize.width > 0, imgSize.height > 0,
              visible.width > 0, visible.height > 0 else { return }

        let scale = min(visible.width / imgSize.width,
                        visible.height / imgSize.height,
                        1.0)
        let center = NSPoint(x: imgSize.width / 2, y: imgSize.height / 2)
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.2
                self.animator().setMagnification(scale, centeredAt: center)
            }
        } else {
            setMagnification(scale, centeredAt: center)
        }
        hasFitted = true
    }

    func actualSize() {
        guard let image = imageView.image else { return }
        let center = NSPoint(x: image.size.width / 2, y: image.size.height / 2)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            animator().setMagnification(1.0, centeredAt: center)
        }
    }

    func zoom(by factor: CGFloat, centerInWindow: NSPoint? = nil) {
        let newMag = max(minMagnification, min(maxMagnification, magnification * factor))
        let center: NSPoint
        if let p = centerInWindow, let doc = documentView {
            center = doc.convert(p, from: nil)
        } else if let doc = documentView {
            let v = self.bounds
            let mid = NSPoint(x: v.midX, y: v.midY)
            center = doc.convert(mid, from: self)
        } else {
            center = .zero
        }
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            animator().setMagnification(newMag, centeredAt: center)
        }
    }

    // MARK: - 鼠标 & 键盘

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 {
            if abs(magnification - 1.0) > 0.001 {
                actualSize()
            } else {
                fitToWindow(animated: true)
            }
            return
        }
        super.mouseDown(with: event)
    }

    override func scrollWheel(with event: NSEvent) {
        // 按住 Cmd 或 Option 时滚轮缩放，否则按默认（平移 / 系统级缩放手势）
        if event.modifierFlags.contains(.command) || event.modifierFlags.contains(.option) {
            let delta = event.scrollingDeltaY
            guard delta != 0 else { return }
            let factor: CGFloat = 1.0 + (delta * 0.01)
            zoom(by: factor, centerInWindow: event.locationInWindow)
            return
        }
        super.scrollWheel(with: event)
    }

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        if let chars = event.charactersIgnoringModifiers {
            switch chars {
            case "+", "=":
                zoom(by: 1.25); return
            case "-", "_":
                zoom(by: 0.8); return
            case "0":
                fitToWindow(animated: true); return
            case "1":
                actualSize(); return
            default:
                break
            }
        }
        super.keyDown(with: event)
    }

    // MARK: - 尺寸变化时自动适应（仅第一次或当用户尚未手动缩放时）

    override func layout() {
        super.layout()
        if !hasFitted, imageView.image != nil {
            fitToWindow(animated: false)
        }
    }
}

/// 让 documentView 使用左上原点坐标，配合 NSImageView 的居中显示更自然
private final class FlippedContainerView: NSView {
    override var isFlipped: Bool { false }
}
