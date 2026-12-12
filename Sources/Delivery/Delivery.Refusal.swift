extension Delivery {
    public enum Refusal: Swift.Error, Swift.Hashable, Swift.Sendable {
        case notFound
        case unreadable(Swift.String)
        case settled
        case unavailable
        case exhausted
    }
}
