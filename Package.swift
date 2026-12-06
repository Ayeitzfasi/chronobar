// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Chronobar",
    platforms: [.macOS("13.5")],
    targets: [
        .executableTarget(
            name: "Chronobar",
            path: "Chronobar",
            // The asset catalog needs Xcode's actassetcompiler. build-app.sh makes the icon with iconutil instead.
            exclude: ["Assets.xcassets", "Vendor/Adhan/LICENSE", "Vendor/Adhan/VENDOR.md"]
        ),
        .testTarget(
            name: "ChronobarTests",
            dependencies: ["Chronobar"],
            path: "Tests/ChronobarTests",
            resources: [.copy("Fixtures")]
        ),
    ]
)
