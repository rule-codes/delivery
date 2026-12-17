public import Release_Clever
public import Release_Server

extension Release.Server {
    public static var delivery: Release.Server {
        get throws(Release.Server.Cause) {
            do {
                return Release.Server(
                    product: "delivery-server",
                    repository: try IETF.RFC.`3986`.URI("https://github.com/rule-works/delivery.git"),
                    image: try OCI.Distribution.Reference("ghcr.io/rule-codes/delivery-server"),
                    health: try IETF.RFC.`3986`.URI("https://delivery.rule.codes/health"),
                    toolchain: try .static644,
                    platform: try OCI.Image.Platform("linux/amd64"),
                    folder: "delivery-server",
                    check: try .delivery
                )
            } catch {
                throw Release.Server.Cause("\(error)")
            }
        }
    }
}

extension Release.Server.Toolchain {
    /// Swift 6.4.4 and its static Linux SDK.
    static var static644: Self {
        get throws(Release.Server.Cause) {
            guard let checksum = NIST.FIPS.`180`.`4`.Digest(hex: "3360d7f1266fa76c74dd5ab91faab000486d536b3fcebea7166e36580c398e2c") else {
                throw Release.Server.Cause("the SDK's checksum is no SHA-256 digest")
            }
            do {
                return Self(
                    version: .init(major: 6, minor: 4, patch: 4),
                    sdk: try .init("swift-6.4.4-RELEASE_static-linux-0.1.0"),
                    bundle: try IETF.RFC.`3986`.URI(
                        "https://download.swift.org/swift-6.4.4-release/static-sdk/swift-6.4.4-RELEASE/swift-6.4.4-RELEASE_static-linux-0.1.0.artifactbundle.tar.gz"
                    ),
                    checksum: checksum,
                    triple: try LLVM.Triple("x86_64-swift-linux-musl")
                )
            } catch {
                throw Release.Server.Cause("\(error)")
            }
        }
    }
}

extension Release.Server.Host.Clever {
    /// The Clever Cloud application that runs the image for the product's users.
    public static let deliveryProduction = Release.Server.Host.Clever(id: "app_192124ef-3f0f-4ccc-8344-1095c80654f9", name: "delivery-production")
}
