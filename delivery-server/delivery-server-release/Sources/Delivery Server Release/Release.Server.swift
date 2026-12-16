public import Release_Clever
public import Release_Server

extension Release.Server {
    public static let delivery = Release.Server(
        product: "delivery-server",
        repository: "https://github.com/rule-works/delivery.git",
        image: "ghcr.io/rule-codes/delivery-server",
        health: "https://delivery.rule.codes/health",
        toolchain: .init(
            version: "6.4.4",
            sdk: "swift-6.4.4-RELEASE_static-linux-0.1.0",
            bundle: "https://download.swift.org/swift-6.4.4-release/static-sdk/swift-6.4.4-RELEASE/swift-6.4.4-RELEASE_static-linux-0.1.0.artifactbundle.tar.gz",
            checksum: "3360d7f1266fa76c74dd5ab91faab000486d536b3fcebea7166e36580c398e2c"
        ),
        folder: "delivery-server",
        check: .delivery
    )
}

extension Release.Server.Host.Clever {
    /// The Clever Cloud application that runs the image for the product's users.
    public static let deliveryProduction = Release.Server.Host.Clever(id: "app_192124ef-3f0f-4ccc-8344-1095c80654f9", name: "delivery-production")
}
