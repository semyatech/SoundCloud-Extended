import AppKit
import SwiftUI

@MainActor
final class ImageCache {
    static let shared = ImageCache()

    private let cache: NSCache<NSURL, NSImage> = {
        let c = NSCache<NSURL, NSImage>()
        c.countLimit = 250
        return c
    }()

    func image(for url: URL) -> NSImage? {
        cache.object(forKey: url as NSURL)
    }

    func store(_ image: NSImage, for url: URL) {
        cache.setObject(image, forKey: url as NSURL)
    }
}

struct CachedAsyncImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var loadedImage: NSImage?

    var body: some View {
        Group {
            if let loadedImage {
                Image(nsImage: loadedImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                placeholder()
            }
        }
        .task(id: url) {
            await loadIfNeeded()
        }
    }

    private func loadIfNeeded() async {
        guard let url else {
            loadedImage = nil
            return
        }
        if let cached = ImageCache.shared.image(for: url) {
            loadedImage = cached
            return
        }
        loadedImage = nil
        guard let (data, _) = try? await URLSession.shared.data(from: url),
              !Task.isCancelled,
              let image = NSImage(data: data) else {
            return
        }
        ImageCache.shared.store(image, for: url)
        loadedImage = image
    }
}
