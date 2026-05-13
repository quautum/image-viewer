import AppKit
import SwiftUI
import ImageIO

final class ImageStore: ObservableObject {
    @Published private(set) var directory: URL? = nil
    @Published private(set) var images: [URL] = []
    @Published var currentIndex: Int = 0

    static let supportedExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif",
        "gif", "tif", "tiff", "bmp", "webp", "ico"
    ]

    var currentURL: URL? {
        guard images.indices.contains(currentIndex) else { return nil }
        return images[currentIndex]
    }

    // 接收 Finder 双击 / 命令行参数 / 菜单"打开…"
    func openFiles(_ urls: [URL]) {
        guard let first = urls.first else { return }
        var isDir: ObjCBool = false
        if FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir), isDir.boolValue {
            loadDirectory(first, selecting: nil)
        } else {
            loadDirectory(first.deletingLastPathComponent(), selecting: first)
        }
    }

    private func loadDirectory(_ dir: URL, selecting: URL?) {
        let fm = FileManager.default
        let items = (try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        )) ?? []

        let imgs = items
            .filter { ImageStore.supportedExtensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }

        self.directory = dir
        self.images = imgs
        if let target = selecting, let idx = imgs.firstIndex(of: target) {
            self.currentIndex = idx
        } else {
            self.currentIndex = 0
        }
    }

    func selectIndex(_ index: Int) {
        guard images.indices.contains(index) else { return }
        currentIndex = index
    }

    func next() {
        guard !images.isEmpty else { return }
        currentIndex = min(currentIndex + 1, images.count - 1)
    }

    func previous() {
        guard !images.isEmpty else { return }
        currentIndex = max(currentIndex - 1, 0)
    }
}

/// 缩略图缓存：在后台线程使用 ImageIO 生成低分辨率缩略图，避免一次性加载大图。
final class ThumbnailCache: @unchecked Sendable {
    static let shared = ThumbnailCache()

    private let cache = NSCache<NSURL, NSImage>()
    private let queue = DispatchQueue(label: "imageviewer.thumbnail",
                                      qos: .userInitiated,
                                      attributes: .concurrent)

    private init() {
        cache.countLimit = 800
    }

    func thumbnail(for url: URL, maxPixel: CGFloat, completion: @escaping (NSImage?) -> Void) {
        if let cached = cache.object(forKey: url as NSURL) {
            completion(cached)
            return
        }
        queue.async { [weak self] in
            let image = ThumbnailCache.generate(url: url, maxPixel: maxPixel)
            if let image = image {
                self?.cache.setObject(image, forKey: url as NSURL)
            }
            DispatchQueue.main.async { completion(image) }
        }
    }

    private static func generate(url: URL, maxPixel: CGFloat) -> NSImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixel)
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary) else {
            return nil
        }
        return NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height))
    }
}
