# Emdi

A markdown viewer for macOS that only views. Double-click a `.md` file and
read it, rendered, in a plain window: no project, no sidebar, no editor.

- **Read-only.** Emdi never writes to your files. When a file changes on
  disk, the window shows the new text and keeps your place.
- **GitHub-flavoured markdown.** Tables, task lists, footnotes, alerts
  (`> [!NOTE]`), front matter, and the HTML that READMEs use.
- **Code is highlighted**, in about 65 languages.
- **Mermaid diagrams are drawn** from ` ```mermaid ` blocks.
- **Themes and fonts.** GitHub, Solarized, One, Gruvbox, Tokyo Night, Rosé
  Pine, Dracula, Nord, Monokai, Night Owl and Xcode, light and dark,
  following the system or fixed; any installed font for text and for code.
- **Private.** Showing a document makes no network request. Remote images
  load only if you turn them on.

## Install

With [Homebrew](https://brew.sh):

```sh
brew install --cask lemehmet/emdi/emdi
```

Naming the cask in full trusts it for Homebrew's third-party tap check. The
app is signed with Developer ID and notarized by Apple, so it opens without a
Gatekeeper prompt. Or download the `.zip` from
[releases](https://github.com/lemehmet/emdi/releases); each ships a SHA-256
checksum:

```sh
shasum -a 256 -c Emdi-0.1.0.zip.sha256
```

Emdi is not on the Mac App Store.

## Make it the default

Choose **Emdi ▸ Make Emdi the Default Markdown Viewer** (or the button in
Settings). macOS asks you to confirm. From then on a double-clicked markdown
file opens in Emdi. To change it back, use **Get Info ▸ Open with ▸ Change
All…** in Finder.

From a terminal, `open -a Emdi README.md` works whatever the default is.

## Using it

| | |
|---|---|
| Open a file | ⌘O, drag onto the Dock icon, or **File ▸ Open Recent** |
| Find | ⌘F, then ⌘G and ⇧⌘G |
| Text size | ⌘+ and ⌘−, ⌘0 for the default |
| Theme | **View ▸ Theme** |
| Fonts and width | **Emdi ▸ Settings…** (⌘,) |
| Edit the file | ⌘E hands it to an editor you choose in Settings |
| Show in Finder | ⇧⌘R |
| Print or save as PDF | ⌘P |

Links to other markdown files open in Emdi. Web and mail links open in your
browser and mail app. A link to any other local file shows it in Finder; it is
never opened or run.

With no window left, Emdi quits.

## Privacy and safety

- No analytics, no crash reporter, no update checks, no account.
- A document is shown, never run. Markdown may contain HTML, so it is
  sanitized, and the page it is shown in is forbidden scripts of any kind
  except the app's own. Remote images are off by default, because fetching
  one tells a server you opened the file.
- Emdi is not sandboxed, so that it can show the images that sit beside a
  document. It asks for no permissions and has no entitlements.

[`SECURITY.md`](SECURITY.md) has the details.

## Requirements

macOS 26 or newer, Apple Silicon or Intel.

## Building from source

Requires Xcode 27 and [mise](https://mise.jdx.dev), which pins
[Tuist](https://tuist.dev):

```sh
mise install
mise exec -- tuist generate
```

That opens `Emdi.xcworkspace`. The generated project is never committed.
From the command line:

```sh
mise exec -- tuist test EmdiCore --no-selective-testing   # logic
mise exec -- tuist test Emdi --no-selective-testing       # the page, in a real web view
mise exec -- tuist build Emdi
```

## Acknowledgements

The page is drawn with [markdown-it](https://github.com/markdown-it/markdown-it),
[DOMPurify](https://github.com/cure53/DOMPurify),
[highlight.js](https://highlightjs.org) and [Mermaid](https://mermaid.js.org),
bundled with the app. [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) lists
them and their licences.

## License

[Apache-2.0](LICENSE).
