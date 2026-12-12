public import Time

extension Delivery.Message {
    public enum Standing: Swift.Hashable, Swift.Sendable {
        case waiting(due: Time.Instant)
        case delivered(at: Time.Instant)
        case failed(at: Time.Instant)
        case cancelled(at: Time.Instant)
    }
}

extension Delivery.Message.Standing {
    public init(of message: Delivery.Message, after attempts: [Delivery.Attempt]) {
        let last = attempts.max { $0.number < $1.number }
        self =
            if let last, Delivery.Attempt.Outcome.delivered(last.outcome) {
                .delivered(at: last.at)
            } else if let cancelled = message.cancelled {
                .cancelled(at: cancelled)
            } else if let last {
                last.next.map { .waiting(due: $0) } ?? .failed(at: last.at)
            } else {
                .waiting(due: message.due)
            }
    }
}
