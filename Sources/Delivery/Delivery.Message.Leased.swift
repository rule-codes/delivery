extension Delivery.Message {
    public struct Leased: Swift.Hashable, Swift.Sendable {
        public let message: Delivery.Message
        public let owner: Delivery.Owner
        public let number: Swift.Int

        public init(message: Delivery.Message, owner: Delivery.Owner, number: Swift.Int) {
            self.message = message
            self.owner = owner
            self.number = number
        }
    }
}
