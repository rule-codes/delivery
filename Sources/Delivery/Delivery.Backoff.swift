extension Delivery {
    public struct Backoff: Swift.Hashable, Swift.Sendable {
        public let first: Swift.Int
        public let ceiling: Swift.Int

        public init(first: Swift.Int, ceiling: Swift.Int) {
            self.first = first
            self.ceiling = ceiling
        }
    }
}

extension Delivery.Backoff {
    public static let standard = Self(first: 10, ceiling: 3600)

    public static func delay(after number: Swift.Int, in backoff: Self) -> Swift.Int {
        var delay = Swift.max(backoff.first, 0)
        var made = 1
        while made < number, delay < backoff.ceiling {
            delay *= 2
            made += 1
        }
        return Swift.min(delay, backoff.ceiling)
    }
}
