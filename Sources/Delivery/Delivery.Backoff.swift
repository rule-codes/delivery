public import Cardinal

extension Delivery {
    public struct Backoff: Swift.Hashable, Swift.Sendable {
        public let first: Cardinal
        public let ceiling: Cardinal

        public init(first: Cardinal, ceiling: Cardinal) {
            self.first = first
            self.ceiling = ceiling
        }
    }
}

extension Delivery.Backoff {
    public static let standard = Self(first: 10, ceiling: 3600)

    public static func delay(after number: Cardinal, in backoff: Self) -> Cardinal {
        var delay = backoff.first
        var made: Cardinal = 1
        while made < number, delay < backoff.ceiling {
            delay += delay
            made += 1
        }
        return Swift.min(delay, backoff.ceiling)
    }
}
