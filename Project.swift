import ProjectDescription

// Emdi — a read-only markdown viewer for macOS.
//
// Layout:
//   - `EmdiCore`  Foundation only. Everything that can be logic without a
//                 window lives here, with unit tests: the themes, the
//                 settings, what a link may do, which files the page may
//                 load, the page's HTML shell.
//   - `Emdi`      the app: AppKit documents and windows around one WKWebView
//                 per file. The page it shows is App/Viewer (ours) plus
//                 Vendor/WebLibs (markdown-it, DOMPurify, highlight.js,
//                 mermaid; pinned by scripts/vendor-web.sh).
//
// Conventions (see CLAUDE.md):
//   - Deployment floor macOS 26.
//   - Not sandboxed: a viewer handed one file must still read the images
//     beside it. Hardened runtime in every build; no entitlements at all.
//   - Signing is not pinned here, so `tuist generate` works with no Apple
//     team. Release signing is injected by the release workflow.

let appBundleId = "com.lemehmet.emdi"
let macDeployment: DeploymentTargets = .macOS("26.0")

let baseSettings: SettingsDictionary = [
    "SWIFT_VERSION": "6.0",
    "SWIFT_STRICT_CONCURRENCY": "complete",
    "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
    // Version is driven by build settings so the release workflow can set both
    // from the tag.
    "MARKETING_VERSION": "0.0.1",
    "CURRENT_PROJECT_VERSION": "1",
]

// What Finder may hand the app. Markdown first, as its default viewer once
// the user chooses so; plain text only as an alternative in Open With.
let markdownExtensions = ["md", "markdown", "mdown", "mkd", "mkdn", "mdwn", "mdtxt", "mdtext"]

let project = Project(
    name: "Emdi",
    options: .options(
        defaultKnownRegions: ["en"],
        developmentRegion: "en"
    ),
    settings: .settings(
        base: baseSettings,
        configurations: [
            .debug(name: "Debug"),
            .release(name: "Release"),
        ]
    ),
    targets: [
        .target(
            name: "EmdiCore",
            destinations: .macOS,
            product: .framework,
            bundleId: "\(appBundleId).core",
            deploymentTargets: macDeployment,
            infoPlist: .default,
            sources: ["Core/Sources/**"]
        ),
        .target(
            name: "EmdiCoreTests",
            destinations: .macOS,
            product: .unitTests,
            bundleId: "\(appBundleId).core.tests",
            deploymentTargets: macDeployment,
            infoPlist: .default,
            sources: ["Core/Tests/**"],
            dependencies: [.target(name: "EmdiCore")]
        ),
        .target(
            name: "Emdi",
            destinations: .macOS,
            product: .app,
            bundleId: appBundleId,
            deploymentTargets: macDeployment,
            infoPlist: .extendingDefault(with: [
                "CFBundleDisplayName": "Emdi",
                // Tuist's default plist hard-codes 1.0 and 1; the release sets
                // these build settings from the tag, so the plist must use them.
                "CFBundleShortVersionString": "$(MARKETING_VERSION)",
                "CFBundleVersion": "$(CURRENT_PROJECT_VERSION)",
                "LSApplicationCategoryType": "public.app-category.productivity",
                "NSHumanReadableCopyright": "Copyright © 2026 emdi contributors. Apache-2.0.",
                "NSPrincipalClass": "NSApplication",
                "CFBundleDocumentTypes": [
                    [
                        "CFBundleTypeName": "Markdown Document",
                        "CFBundleTypeRole": "Viewer",
                        "LSHandlerRank": "Default",
                        "LSItemContentTypes": ["net.daringfireball.markdown"],
                        "NSDocumentClass": "$(PRODUCT_MODULE_NAME).MarkdownDocument",
                    ],
                    [
                        "CFBundleTypeName": "Text Document",
                        "CFBundleTypeRole": "Viewer",
                        "LSHandlerRank": "Alternate",
                        "LSItemContentTypes": ["public.plain-text"],
                        "NSDocumentClass": "$(PRODUCT_MODULE_NAME).MarkdownDocument",
                    ],
                ],
                // The system declares this type itself; importing it adds the
                // rarer extensions.
                "UTImportedTypeDeclarations": [
                    [
                        "UTTypeIdentifier": "net.daringfireball.markdown",
                        "UTTypeDescription": "Markdown Document",
                        "UTTypeConformsTo": ["public.plain-text"],
                        "UTTypeTagSpecification": [
                            "public.filename-extension": .array(markdownExtensions.map { .string($0) }),
                        ],
                    ],
                ],
            ]),
            sources: ["App/Sources/**"],
            resources: [
                "App/Resources/**",
                // Help ▸ Emdi Help shows the README itself, and the files it
                // links to are there to follow.
                "README.md",
                "SECURITY.md",
                "THIRD_PARTY_NOTICES.md",
                "LICENSE",
                // The page: ours, and the pinned libraries it runs.
                .folderReference(path: "App/Viewer"),
                .folderReference(path: "Vendor/WebLibs"),
            ],
            dependencies: [.target(name: "EmdiCore")],
            // Notarization requires the hardened runtime; every build has it
            // so what is tested is what ships.
            settings: .settings(base: [
                "ENABLE_HARDENED_RUNTIME": "YES",
                "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "",
            ])
        ),
        // Hosted by the app: the page is rendered by a real WKWebView from
        // the app's own bundle, which Core tests cannot do.
        .target(
            name: "EmdiTests",
            destinations: .macOS,
            product: .unitTests,
            bundleId: "\(appBundleId).tests",
            deploymentTargets: macDeployment,
            infoPlist: .default,
            sources: ["App/Tests/*.swift"],
            resources: [.folderReference(path: "App/Tests/Fixtures")],
            dependencies: [.target(name: "Emdi")]
        ),
    ]
)
