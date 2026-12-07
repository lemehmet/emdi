import Foundation

/// The HTML document every window loads. It carries no text of the user's:
/// the markdown is handed to the page's script afterwards, as a value.
public enum PageShell {
    /// What the page may load, enforced by WebKit whatever the markdown says
    /// and whatever the sanitizer lets through. Scripts and styles only from
    /// the app's bundle (mermaid writes inline styles, hence 'unsafe-inline'
    /// for styles alone); images only through the app, or from the web when
    /// the user turned remote images on; nothing else at all.
    public static func contentSecurityPolicy(remoteImages: Bool) -> String {
        let app = "\(PageAddress.scheme)://\(PageAddress.appHost)"
        let images = ["\(PageAddress.scheme):", "data:"] + (remoteImages ? ["https:", "http:"] : [])
        return [
            "default-src 'none'",
            "script-src \(app)",
            "style-src \(app) 'unsafe-inline'",
            "img-src \(images.joined(separator: " "))",
            "font-src \(app) data:",
            "base-uri 'none'",
            "form-action 'none'",
        ].joined(separator: "; ")
    }

    static let scripts = [
        "WebLibs/markdown-it.min.js",
        "WebLibs/markdown-it-footnote.min.js",
        "WebLibs/markdown-it-task-lists.min.js",
        "WebLibs/purify.min.js",
        "WebLibs/highlight.min.js",
        "Viewer/viewer.js",
    ]

    public static func html(remoteImages: Bool) -> String {
        let scriptTags = scripts.map { "<script src=\"\(PageAddress.appURL($0))\"></script>" }.joined(separator: "\n")
        return """
        <!doctype html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="\(contentSecurityPolicy(remoteImages: remoteImages))">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <link rel="stylesheet" href="\(PageAddress.appURL("Viewer/viewer.css"))">
        <link rel="stylesheet" id="code-style">
        \(scriptTags)
        </head>
        <body>
        <main id="content" class="markdown"></main>
        </body>
        </html>
        """
    }
}
