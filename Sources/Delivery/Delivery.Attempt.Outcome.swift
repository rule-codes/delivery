extension Delivery.Attempt {
    public enum Outcome: Swift.Hashable, Swift.Sendable {
        case answered(status: Swift.Int)
        case unreachable
    }
}

extension Delivery.Attempt.Outcome {
    public static func delivered(_ outcome: Self) -> Swift.Bool {
        switch outcome {
        case .answered(let status): (200..<300).contains(status)
        case .unreachable: false
        }
    }
}
