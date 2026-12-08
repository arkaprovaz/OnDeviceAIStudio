// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "OnDeviceAIStudio",
    platforms: [
        .macOS("26.0")
    ],
    products: [
        .executable(
            name: "OnDeviceAIStudio",
            targets: ["OnDeviceAIStudio"]
        )
    ],
    targets: [
        .executableTarget(
            name: "OnDeviceAIStudio",
            path: "Sources/OnDeviceAIStudio",
            linkerSettings: [
                .linkedFramework("FoundationModels"),
                .linkedFramework("NaturalLanguage"),
                .linkedFramework("Vision"),
                .linkedFramework("PDFKit"),
                .linkedFramework("SwiftUI"),
                .linkedFramework("AppKit")
            ]
        )
    ]
)
