public import Cardinal

extension Delivery {
    public struct Usage: Swift.Hashable, Swift.Sendable {
        public let attempts: Cardinal

        public init(attempts: Cardinal) {
            self.attempts = attempts
        }
    }
}
