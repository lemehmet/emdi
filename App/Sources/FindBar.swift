import AppKit

/// The strip under the title bar that ⌘F shows: a search field, previous and
/// next, and Done.
@MainActor
final class FindBar: NSView, NSSearchFieldDelegate {
    /// Find the text, forwards or backwards.
    var onFind: (String, _ backwards: Bool) -> Void = { _, _ in }
    var onClose: () -> Void = {}

    private let field = NSSearchField()
    private let steps = NSSegmentedControl(
        images: [
            NSImage(systemSymbolName: "chevron.left", accessibilityDescription: "Previous")!,
            NSImage(systemSymbolName: "chevron.right", accessibilityDescription: "Next")!,
        ],
        trackingMode: .momentary, target: nil, action: nil)
    private let done = NSButton(title: "Done", target: nil, action: nil)

    static let height: CGFloat = 36

    override init(frame: NSRect) {
        super.init(frame: frame)
        field.placeholderString = "Find in document"
        field.delegate = self
        field.sendsWholeSearchString = true
        field.target = self
        field.action = #selector(next(_:))
        steps.target = self
        steps.action = #selector(step(_:))
        steps.segmentStyle = .separated
        done.target = self
        done.action = #selector(close(_:))
        done.bezelStyle = .rounded
        done.controlSize = .small
        steps.controlSize = .small
        field.controlSize = .regular

        let row = NSStackView(views: [field, steps, done])
        row.orientation = .horizontal
        row.spacing = 8
        row.edgeInsets = NSEdgeInsets(top: 0, left: 12, bottom: 0, right: 12)
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        let line = NSBox()
        line.boxType = .separator
        line.translatesAutoresizingMaskIntoConstraints = false
        addSubview(line)
        NSLayoutConstraint.activate([
            heightAnchor.constraint(equalToConstant: Self.height),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    var searchText: String { field.stringValue }

    func focus() {
        window?.makeFirstResponder(field)
        field.selectText(nil)
    }

    @objc private func next(_ sender: Any?) {
        let backwards = NSApp.currentEvent?.modifierFlags.contains(.shift) == true
        onFind(field.stringValue, backwards)
    }

    @objc private func step(_ sender: NSSegmentedControl) {
        onFind(field.stringValue, sender.selectedSegment == 0)
    }

    @objc private func close(_ sender: Any?) { onClose() }

    // Escape closes the bar.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
        if selector == #selector(NSResponder.cancelOperation(_:)) {
            onClose()
            return true
        }
        return false
    }
}
