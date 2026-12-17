// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Qiao",
    platforms: [
        // The settings window uses SwiftUI APIs from macOS 14, as Dukou does.
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Qiao", targets: ["Qiao"])
    ],
    targets: [
        .executableTarget(
            name: "Qiao",
            swiftSettings: [.swiftLanguageMode(.v5)],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon")
            ]
        )
    ]
)
