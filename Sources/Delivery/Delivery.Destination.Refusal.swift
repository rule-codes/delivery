extension Delivery.Destination {
    public enum Refusal: Swift.Error, Swift.Hashable, Swift.Sendable {
        case unreadable
        case scheme
        case host
        case unreachable
    }
}
