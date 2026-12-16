// swift-tools-version: 6.4

import PackageDescription

// The release of delivery-server: its values and the one-line command that releases with them (`swift run --package-path <this folder>`).
// A package of its own in the server's folder, so that starting a release resolves only rule-codes/release and never
// the server's dependencies, whose pins in the checkout are the last release's.
let package = Package(
    name: "delivery-server-release",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Delivery Server Release", targets: ["Delivery Server Release"]),
        .executable(name: "delivery-server-release", targets: ["delivery-server-release"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/release", branch: "main", traits: ["Command"])
    ],
    targets: [
        .target(
            name: "Delivery Server Release",
            dependencies: [
                .product(name: "Release Server", package: "release"),
                .product(name: "Release Clever", package: "release"),
            ]
        ),
        .executableTarget(
            name: "delivery-server-release",
            dependencies: [
                .target(name: "Delivery Server Release"),
                .product(name: "Release Command", package: "release"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
