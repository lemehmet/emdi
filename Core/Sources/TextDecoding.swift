import Foundation

/// A file's bytes as text. Markdown is UTF-8 nearly always; a viewer still
/// shows something for a file that is not, rather than refusing it.
public enum TextDecoding {
    public static func text(from data: Data) -> String {
        if data.starts(with: [0xEF, 0xBB, 0xBF]) {
            return String(decoding: data.dropFirst(3), as: UTF8.self)
        }
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]), let text = String(data: data, encoding: .utf16) {
            return text
        }
        if let text = String(data: data, encoding: .utf8) { return text }
        // Every byte is a character in Windows-1252's superset, so this
        // cannot fail; a wrong guess still shows the ASCII correctly.
        return String(data: data, encoding: .windowsCP1252) ?? String(decoding: data, as: UTF8.self)
    }
}
