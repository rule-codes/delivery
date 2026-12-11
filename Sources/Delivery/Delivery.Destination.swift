public import IETF_RFC_3986
import IETF_RFC_4007
import IETF_RFC_6890

extension Delivery {
    public struct Destination: Swift.Hashable, Swift.Sendable {
        public let uri: IETF.RFC.`3986`.URI

        public init(_ text: some Swift.StringProtocol) throws(Delivery.Destination.Refusal) {
            let uri: IETF.RFC.`3986`.URI
            do throws(IETF.RFC.`3986`.Error) {
                uri = try IETF.RFC.`3986`.URI(text)
            } catch {
                throw .unreadable
            }
            guard let scheme = uri.scheme, scheme.rawValue == "http" || scheme.rawValue == "https" else { throw .scheme }
            guard let host = uri.host else { throw .host }
            guard Self.reaches(host) else { throw .unreachable }
            self.uri = uri
        }

        package init(kept text: Swift.String) {
            self.uri = IETF.RFC.`3986`.URI(unchecked: text)
        }
    }
}

extension Delivery.Destination {
    static func reaches(_ host: IETF.RFC.`3986`.URI.Host) -> Swift.Bool {
        switch host {
        case .ipv4(let address):
            return IETF.RFC.`6890`.IPv4.isGloballyReachable(address)

        case .ipv6(let scoped):
            return scoped.zone == nil && IETF.RFC.`6890`.IPv6.isGloballyReachable(scoped.address)

        case .registeredName(let name):
            let lowered = name.lowercased()
            return !lowered.isEmpty && lowered != "localhost" && !lowered.hasSuffix(".localhost")
        }
    }
}
