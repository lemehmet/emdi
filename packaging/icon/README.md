# App icon

`Emdi-Icon-1024.png` is the 1024×1024 master, and the macOS sizes in
`App/Resources/Assets.xcassets/AppIcon.appiconset` are made from it. Both are
drawn by `make-icon.swift`:

```sh
swift packaging/icon/make-icon.swift
```

The master is opaque, and on purpose. macOS 26 clips an opaque full-square
icon to its own app-icon shape. An icon with transparent corners is treated
as a different shape and placed inside a light container instead.

The mark is the [Markdown mark](https://github.com/dcurtis/markdown-mark)
(CC0), redrawn.
