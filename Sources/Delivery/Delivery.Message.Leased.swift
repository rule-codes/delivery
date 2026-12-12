public import Cardinal

extension Delivery.Message {
    public struct Leased: Swift.Hashable, Swift.Sendable {
        public let message: Delivery.Message
        public let owner: Delivery.Owner
        public let number: Cardinal

        public init(message: Delivery.Message, owner: Delivery.Owner, number: Cardinal) {
            self.message = message
            self.owner = owner
            self.number = number
        }
    }
}
