extension Delivery.Message {
    public struct Leased: Swift.Hashable, Swift.Sendable {
        public let message: Delivery.Message
        public let number: Swift.Int

        public init(message: Delivery.Message, number: Swift.Int) {
            self.message = message
            self.number = number
        }
    }
}
