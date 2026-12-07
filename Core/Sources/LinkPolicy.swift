import Foundation

public enum MarkdownFile {
    /// The extensions a link must end in to open in the app (Project.swift
    /// declares the same list to the system).
    public static let extensions: Set<String> = ["md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdtxt", "mdtext"]

    public static func isMarkdown(_ url: URL) -> Bool { extensions.contains(url.pathExtension.lowercased()) }
}

/// What following a link does. The page itself never navigates anywhere but
/// within the document it shows.
public enum LinkAction: Equatable, Sendable {
    /// The document itself, or a place in it: the web view may go there.
    case stay
    /// Another markdown file: open it as a document.
    case openDocument(URL)
    /// A web or mail address: hand it to the system's handler.
    case openExternally(URL)
    /// Any other local file: show it in Finder. It is never opened, because
    /// a document is not trusted to launch what it points at.
    case reveal(URL)
    case ignore

    public static func action(for target: URL, page: URL) -> LinkAction {
        switch target.scheme?.lowercased() {
        case PageAddress.scheme:
            guard let file = PageAddress.fileURL(for: target) else { return .ignore }
            if file == PageAddress.fileURL(for: page) { return .stay }
            return local(file)
        case "file":
            return local(target.standardizedFileURL)
        case "http", "https", "mailto":
            return .openExternally(target)
        default:
            return .ignore
        }
    }

    private static func local(_ file: URL) -> LinkAction {
        MarkdownFile.isMarkdown(file) ? .openDocument(file) : .reveal(file)
    }
}
