extension Delivery.Account {
    /// The two secrets an account's deliveries are signed with: `current` signs, `next` is the one after a rotation.
    public struct Signing: Swift.Hashable, Swift.Sendable {
        public let current: Swift.String
        public let next: Swift.String

        public init(current: Swift.String, next: Swift.String) {
            self.current = current
            self.next = next
        }
    }
}
