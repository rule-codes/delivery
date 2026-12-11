extension Delivery {
    public struct Header: Swift.Hashable, Swift.Sendable {
        public let name: Swift.String
        public let value: Swift.String

        public init(name: Swift.String, value: Swift.String) {
            self.name = name
            self.value = value
        }
    }
}
