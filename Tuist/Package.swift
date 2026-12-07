// swift-tools-version: 6.0
import PackageDescription

#if TUIST
import struct ProjectDescription.PackageSettings

// Deliberately empty: Emdi has no Swift package dependencies. The JavaScript
// the viewer page runs is vendored under Vendor/WebLibs (scripts/vendor-web.sh).
let packageSettings = PackageSettings(productTypes: [:])
#endif

let package = Package(
    name: "EmdiDependencies",
    dependencies: []
)
