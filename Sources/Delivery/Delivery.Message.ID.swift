extension Delivery.Message {
    public struct ID: Swift.Hashable, Swift.Sendable {
        public let text: Swift.String

        public init(_ text: Swift.String) {
            self.text = text
        }
    }
}
