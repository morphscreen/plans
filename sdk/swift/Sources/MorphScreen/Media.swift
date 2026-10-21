// Where pictures may load from. An answer's image URLs are the model's:
// loading one tells its host who is reading, and a URL can carry what the
// screen holds out to anyone. So only the API's media origin (the photos it
// found) and the app's own hosts load; any other image shows its description
// in a tile, an avatar its initials.

import SwiftUI

public struct MediaPolicy: Sendable {
    /// The API's media origin, like https://api.example.com.
    public var origin: URL?
    /// The app's own image hosts ("cdn.example.com").
    public var hosts: [String]

    public init(origin: URL? = nil, hosts: [String] = []) {
        self.origin = origin
        self.hosts = hosts
    }

    /// The URL to load for `src`, if it may load: https (http on this
    /// machine) from an allowed host. A photo from our proxy at `width`
    /// pixels, where the proxy has that size.
    func url(_ src: String, width: Int? = nil) -> URL? {
        guard let u = URL(string: src), let scheme = u.scheme?.lowercased(), let host = u.host?.lowercased() else { return nil }
        let local = host == "localhost" || host == "127.0.0.1" || host == "::1"
        guard scheme == "https" || (scheme == "http" && local) else { return nil }
        let at = u.port.map { "\(host):\($0)" } ?? host
        let allowed = [origin.flatMap { o in o.host.map { h in o.port.map { "\(h.lowercased()):\($0)" } ?? h.lowercased() } }].compactMap { $0 } + hosts.map { $0.lowercased() }
        guard allowed.contains(at) else { return nil }
        if let width, u.path.contains("/v1/media/images/"), u.query == nil {
            return URL(string: src + "?w=\(width)")
        }
        return u
    }
}

struct MediaKey: EnvironmentKey {
    static let defaultValue = MediaPolicy()
}

extension EnvironmentValues {
    var morphMedia: MediaPolicy {
        get { self[MediaKey.self] }
        set { self[MediaKey.self] = newValue }
    }
}

/// A photo, or its description in a tile when it can't or mustn't load; its
/// credit under it.
struct Photo: View {
    let src: String
    let alt: String
    var credit: [Span] = []
    /// Width over height of the frame; the photo fills it, cropped.
    var aspect: CGFloat = 3 / 2
    /// The width to ask our proxy for.
    var width = 960
    @Environment(\.morphMedia) private var media

    var body: some View {
        let url = media.url(src, width: width)
        VStack(alignment: .leading, spacing: Tokens.s1) {
            if let inline = inlineImage(src) {
                // An image written into the answer (data:image/...): nothing loads, as on the web.
                framed(inline.resizable()).clipShape(RoundedRectangle(cornerRadius: Theme.radius)).accessibilityLabel(alt)
            } else if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case let .success(image):
                        framed(image.resizable())
                    case .failure:
                        tile
                    default:
                        Theme.tile.aspectRatio(aspect, contentMode: .fit)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Theme.radius))
                .accessibilityLabel(alt)
                if !credit.isEmpty {
                    inlineText(credit).type(\.caption).foregroundColor(Theme.ink3).tint(Theme.ink3).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                tile
            }
        }
    }

    private func framed(_ image: Image) -> some View {
        Color.clear.aspectRatio(aspect, contentMode: .fit).frame(maxWidth: .infinity).overlay(image.scaledToFill()).clipped()
    }

    private var tile: some View {
        Text(keepIDs(alt.isEmpty ? "Image" : alt))
            .type(\.footnote)
            .foregroundColor(Theme.ink3)
            .multilineTextAlignment(.center)
            .padding(Tokens.s2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(aspect, contentMode: .fit)
            .background(Theme.tile, in: RoundedRectangle(cornerRadius: Theme.radius))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(alt)
            .accessibilityAddTraits(.isImage)
    }
}

/// A data:image/... URI's picture, decoded here (it loads nothing).
func inlineImage(_ src: String) -> Image? {
    guard src.lowercased().hasPrefix("data:image/"), let comma = src.firstIndex(of: ","), src[..<comma].hasSuffix(";base64"),
          let data = Data(base64Encoded: String(src[src.index(after: comma)...]), options: .ignoreUnknownCharacters) else { return nil }
    #if canImport(UIKit)
    return UIImage(data: data).map { Image(uiImage: $0) }
    #else
    return NSImage(data: data).map { Image(nsImage: $0) }
    #endif
}

/// An icon from the core: its path (M, L, C and Z, absolute or relative, on
/// Phosphor's 256-unit grid) filled in the text's color at `size` points.
struct IconView: View {
    let path: String
    var size: CGFloat = 16

    var body: some View {
        IconShape(path: path).frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// A Phosphor icon: its path on a 256 grid.
struct IconShape: Shape {
    let path: String

    func path(in rect: CGRect) -> Path {
        SVGShape(d: path, grid: 256).path(in: rect)
    }
}


