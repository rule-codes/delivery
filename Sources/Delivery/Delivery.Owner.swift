extension Delivery {
    public struct Owner: Swift.Hashable, Swift.Sendable {
        public let name: Swift.String

        public init(_ name: Swift.String) {
            self.name = name
        }
    }
}

extension Delivery.Owner: Swift.LosslessStringConvertible {
    public var description: Swift.String { name }
}
