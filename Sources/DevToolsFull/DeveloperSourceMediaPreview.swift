import AppKit
import AVKit
import CoreText
import SwiftUI

/// Sources' view of an image or a font, as WebKit's Sources shows them: the
/// picture at its own size (smaller if it doesn't fit), or the font's name
/// and a specimen. Opened from Group by Type's Images and Fonts.
struct DeveloperSourceMediaPreview: View {
    let resource: DeveloperToolsSession.Resource
    let data: Data?

    var body: some View {
        Group {
            if resource.type == "Media" {
                media
            } else if let data {
                if resource.type == "Font" { font(data) } else { image(data) }
            } else {
                Text("Loading…").foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor).opacity(0.4))
    }

    /// Video or audio, played from its address by the system's player. A
    /// blob: address (a stream a page builds itself) lives only in that
    /// page, so it can't be played here.
    @ViewBuilder private var media: some View {
        if let url = URL(string: resource.url), ["http", "https", "data"].contains(url.scheme?.lowercased() ?? "") {
            VStack(spacing: 8) {
                VideoPlayer(player: AVPlayer(url: url))
                    .id(resource.url)
                    .frame(minHeight: 200)
                Text(url.lastPathComponent).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(12)
        } else {
            Text("This media is a stream the page builds itself, so it can only play on the page.")
                .foregroundStyle(.secondary).multilineTextAlignment(.center).padding()
        }
    }

    @ViewBuilder private func image(_ data: Data) -> some View {
        if let picture = NSImage(data: data) {
            VStack(spacing: 10) {
                Image(nsImage: picture)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: picture.size.width, maxHeight: picture.size.height)
                    .background(Checkerboard())
                Text(details(picture, bytes: data.count))
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .padding(20)
        } else {
            Text("This image can't be shown.").foregroundStyle(.secondary)
        }
    }

    private func details(_ picture: NSImage, bytes: Int) -> String {
        let pixels = picture.representations.first.map { "\($0.pixelsWide) × \($0.pixelsHigh) px" }
            ?? "\(Int(picture.size.width)) × \(Int(picture.size.height))"
        return pixels + " · " + ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }

    @ViewBuilder private func font(_ data: Data) -> some View {
        if let descriptor = (CTFontManagerCreateFontDescriptorsFromData(data as CFData) as? [CTFontDescriptor])?.first {
            let name = (CTFontDescriptorCopyAttribute(descriptor, kCTFontDisplayNameAttribute) as? String)
                ?? (CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String) ?? "Font"
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(name).font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                    ForEach([48, 32, 20, 14], id: \.self) { size in
                        Text(size >= 32 ? "Aa Bb Cc 123" : "The quick brown fox jumps over the lazy dog. 0123456789")
                            .font(Font(CTFontCreateWithFontDescriptor(descriptor, CGFloat(size), nil)))
                            .textSelection(.enabled)
                    }
                    Text("ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz\n0123456789 !?&@#%*()[]{}")
                        .font(Font(CTFontCreateWithFontDescriptor(descriptor, 18, nil)))
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } else {
            Text("This font can't be shown.").foregroundStyle(.secondary)
        }
    }

    /// A data: URL's bytes, without asking the page.
    static func decodeDataURL(_ url: String) -> Data? {
        guard url.lowercased().hasPrefix("data:"), let comma = url.firstIndex(of: ",") else { return nil }
        let header = url[url.index(url.startIndex, offsetBy: 5)..<comma]
        let body = String(url[url.index(after: comma)...])
        if header.lowercased().hasSuffix(";base64") { return Data(base64Encoded: body.removingPercentEncoding ?? body) }
        return (body.removingPercentEncoding ?? body).data(using: .utf8)
    }

    /// The grey squares behind a picture with transparent parts.
    private struct Checkerboard: View {
        var body: some View {
            Canvas { context, size in
                let side: CGFloat = 8
                for row in 0..<Int(ceil(size.height / side)) {
                    for column in 0..<Int(ceil(size.width / side)) where (row + column).isMultiple(of: 2) {
                        context.fill(Path(CGRect(x: CGFloat(column) * side, y: CGFloat(row) * side, width: side, height: side)),
                                     with: .color(.gray.opacity(0.18)))
                    }
                }
            }
        }
    }
}
