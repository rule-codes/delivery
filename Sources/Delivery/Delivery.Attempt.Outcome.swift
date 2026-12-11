extension Delivery.Attempt {
    public enum Outcome: Swift.Hashable, Swift.Sendable {
        case answered(status: Swift.Int)
        case unreachable
    }
}

extension Delivery.Attempt.Outcome {
    public var delivered: Swift.Bool {
        switch self {
        case .answered(let status): (200..<300).contains(status)
        case .unreachable: false
        }
    }
}
