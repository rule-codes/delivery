public import Cardinal
public import Time

extension Delivery {
    public struct Attempt: Swift.Hashable, Swift.Sendable {
        public let message: Delivery.Message.ID
        public let number: Cardinal
        public let at: Time.Instant
        public let outcome: Delivery.Attempt.Outcome
        public let next: Time.Instant?

        public init(message: Delivery.Message.ID, number: Cardinal, at: Time.Instant, outcome: Delivery.Attempt.Outcome, next: Time.Instant?) {
            self.message = message
            self.number = number
            self.at = at
            self.outcome = outcome
            self.next = next
        }
    }
}
