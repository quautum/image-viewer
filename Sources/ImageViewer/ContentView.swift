import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var store: ImageStore

    var body: some View {
        HSplitView {
            ThumbnailSidebar()
                .frame(minWidth: 150, idealWidth: 200, maxWidth: 320)

            ImageViewerPane()
                .frame(minWidth: 400)
                .layoutPriority(1)
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - 左侧缩略图栏

struct ThumbnailSidebar: View {
    @EnvironmentObject var store: ImageStore
    private let thumbSize: CGFloat = 130

    var body: some View {
        VStack(spacing: 0) {
            header

            Divider()

            if store.images.isEmpty {
                emptyState
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(Array(store.images.enumerated()), id: \.element) { index, url in
                                ThumbnailCell(
                                    url: url,
                                    size: thumbSize,
                                    isSelected: index == store.currentIndex
                                )
                                .id(index)
                                .onTapGesture { store.selectIndex(index) }
                            }
                        }
                        .padding(10)
                    }
                    .onChange(of: store.currentIndex) { _, newValue in
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(newValue, anchor: .center)
                        }
                    }
                }
            }
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "folder")
                .foregroundColor(.secondary)
            Text(store.directory?.lastPathComponent ?? "未打开目录")
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer()
            if !store.images.isEmpty {
                Text("\(store.images.count)")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill(Color.secondary.opacity(0.15))
                    )
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "photo.stack")
                .font(.system(size: 28))
                .foregroundColor(.secondary)
            Text("没有图片")
                .foregroundColor(.secondary)
                .font(.system(size: 12))
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}

struct ThumbnailCell: View {
    let url: URL
    let size: CGFloat
    let isSelected: Bool

    @State private var image: NSImage? = nil

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.black.opacity(0.08))

                if let img = image {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(2)
                } else {
                    ProgressView().controlSize(.small)
                }
            }
            .frame(width: size, height: size)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(isSelected ? Color.accentColor : Color.clear, lineWidth: 3)
            )

            Text(url.lastPathComponent)
                .font(.system(size: 10))
                .foregroundColor(isSelected ? .primary : .secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: size)
        }
        .contentShape(Rectangle())
        .onAppear {
            ThumbnailCache.shared.thumbnail(for: url, maxPixel: size * 2) { img in
                self.image = img
            }
        }
    }
}

// MARK: - 右侧大图视图

struct ImageViewerPane: View {
    @EnvironmentObject var store: ImageStore

    var body: some View {
        ZStack {
            Color(NSColor.underPageBackgroundColor)
                .ignoresSafeArea()

            if let url = store.currentURL {
                ZoomableImageView(url: url)
                    .id(url)
            } else {
                placeholder
            }

            VStack {
                Spacer()
                if let url = store.currentURL {
                    bottomBar(url: url)
                }
            }
        }
    }

    private var placeholder: some View {
        VStack(spacing: 14) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 72, weight: .light))
                .foregroundColor(.secondary)
            Text("在 Finder 中双击一张图片即可打开本应用")
                .foregroundColor(.secondary)
            Text("或使用 ⌘O 打开")
                .font(.system(size: 11))
                .foregroundColor(.secondary.opacity(0.7))
        }
    }

    private func bottomBar(url: URL) -> some View {
        HStack(spacing: 14) {
            Button(action: { store.previous() }) {
                Image(systemName: "chevron.left")
            }
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(store.currentIndex <= 0)

            Text("\(store.currentIndex + 1) / \(store.images.count)")
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white)

            Button(action: { store.next() }) {
                Image(systemName: "chevron.right")
            }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(store.currentIndex >= store.images.count - 1)

            Divider().frame(height: 14)

            Text(url.lastPathComponent)
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.85))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule().fill(Color.black.opacity(0.55))
        )
        .padding(.bottom, 14)
    }
}
