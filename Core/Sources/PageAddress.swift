import Foundation

/// The addresses the page lives at. Nothing is loaded from `file:` or the
/// web: the app answers every request for the `emdi` scheme itself, which is
/// how it decides, one request at a time, what a document may load.
///
///   emdi://doc/<the file's absolute path>   the document; images beside it
///   emdi://app/Viewer/…, emdi://app/WebLibs/…   the page's own scripts and styles
///
/// The document's address ends in its real path so that a relative link in
/// the markdown (`img/shot.png`, `../other.md`) resolves, by the ordinary
/// rules for URLs, to the address of the file it means.
public enum PageAddress {
    public static let scheme = "emdi"
    public static let documentHost = "doc"
    public static let appHost = "app"
    /// The bundle folders the page may read, by their names in an address.
    public static let appFolders = ["Viewer", "WebLibs"]

    public static func pageURL(for file: URL) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = documentHost
        components.path = file.standardizedFileURL.path
        return components.url!
    }

    /// The file an address under `emdi://doc/` names.
    public static func fileURL(for page: URL) -> URL? {
        guard page.scheme?.lowercased() == scheme, page.host?.lowercased() == documentHost,
              let path = URLComponents(url: page, resolvingAgainstBaseURL: true)?.path, path.hasPrefix("/") else { return nil }
        return URL(fileURLWithPath: path).standardizedFileURL
    }

    public static func appURL(_ path: String) -> String { "\(scheme)://\(appHost)/\(path)" }
}

/// What the app answers a request from the page with.
public enum PageResource: Equatable, Sendable {
    /// The document's own address: the HTML shell.
    case shell
    /// A file in one of the bundle's page folders.
    case bundled(folder: String, path: String, mimeType: String)
    /// An image the document refers to.
    case image(URL, mimeType: String)
    case denied

    /// Only what a page needs. Scripts and styles come from the bundle and
    /// nowhere else; a document can make the page load images, and nothing
    /// that is not an image, however the markdown is written.
    public static func resolve(_ url: URL, document: URL) -> PageResource {
        guard url.scheme?.lowercased() == PageAddress.scheme else { return .denied }
        switch url.host?.lowercased() {
        case PageAddress.appHost:
            let parts = url.pathComponents.filter { $0 != "/" }
            guard parts.count >= 2, PageAddress.appFolders.contains(parts[0]),
                  !parts.contains(where: { $0 == ".." || $0 == "." || $0.contains("/") }),
                  let type = bundledTypes[url.pathExtension.lowercased()] else { return .denied }
            return .bundled(folder: parts[0], path: parts.dropFirst().joined(separator: "/"), mimeType: type)
        case PageAddress.documentHost:
            guard let file = PageAddress.fileURL(for: url) else { return .denied }
            if file.path == document.standardizedFileURL.path { return .shell }
            guard let type = imageTypes[file.pathExtension.lowercased()] else { return .denied }
            return .image(file, mimeType: type)
        default:
            return .denied
        }
    }

    static let bundledTypes = [
        "js": "text/javascript",
        "css": "text/css",
    ]

    static let imageTypes = [
        "png": "image/png", "apng": "image/apng", "jpg": "image/jpeg", "jpeg": "image/jpeg", "gif": "image/gif",
        "webp": "image/webp", "svg": "image/svg+xml", "avif": "image/avif", "heic": "image/heic", "bmp": "image/bmp",
        "ico": "image/x-icon", "tif": "image/tiff", "tiff": "image/tiff",
    ]
}
