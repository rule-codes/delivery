extension Delivery {
    public struct Usage: Swift.Hashable, Swift.Sendable {
        public let attempts: Swift.Int

        public init(attempts: Swift.Int) {
            self.attempts = attempts
        }
    }
}
