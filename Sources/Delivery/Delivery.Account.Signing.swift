extension Delivery.Account {
    public struct Signing: Swift.Hashable, Swift.Sendable {
        public let current: Swift.String
        public let next: Swift.String

        public init(current: Swift.String, next: Swift.String) {
            self.current = current
            self.next = next
        }
    }
}
