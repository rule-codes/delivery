extension Delivery {
    /// What an account used in a span of time. One attempt is one unit, a retry included.
    public struct Usage: Swift.Hashable, Swift.Sendable {
        public let attempts: Swift.Int

        public init(attempts: Swift.Int) {
            self.attempts = attempts
        }
    }
}
