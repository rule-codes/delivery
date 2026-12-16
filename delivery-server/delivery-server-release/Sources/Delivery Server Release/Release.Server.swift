public import Release_Clever
public import Release_Server

extension Release.Server {
    public static let delivery = Release.Server(
        product: "delivery-server",
        repository: "https://github.com/rule-works/delivery.git",
        image: "ghcr.io/rule-codes/delivery-server",
        health: "https://delivery.rule.codes/health",
        toolchain: .init(
            version: "6.4.2",
            sdk: "swift-6.4.2-RELEASE_static-linux-0.1.0",
            bundle: "https://download.swift.org/swift-6.4.2-release/static-sdk/swift-6.4.2-RELEASE/swift-6.4.2-RELEASE_static-linux-0.1.0.artifactbundle.tar.gz",
            checksum: "3786b179936d9cc9e266dd506bd1654176358d7b25288e243359f4d17cc4dc5a"
        ),
        folder: "delivery-server",
        check: .delivery
    )
}

extension Release.Server.Host.Clever {
    /// The Clever Cloud application that runs the image for the product's users.
    public static let deliveryProduction = Release.Server.Host.Clever(id: "app_192124ef-3f0f-4ccc-8344-1095c80654f9", name: "delivery-production")
}
