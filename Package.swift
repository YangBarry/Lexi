// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Lexi",
    platforms: [
        .macOS(.v15)
    ],
    targets: [
        // C shim that talks to macOS DictionaryServices (built-in bilingual dictionary).
        .target(
            name: "CDictionary"
        ),
        // The SwiftUI menu bar app.
        .executableTarget(
            name: "Lexi",
            dependencies: ["CDictionary"],
            linkerSettings: [
                .linkedFramework("CoreServices")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)
