public import Delivery
public import QStash
public import Time

extension QStash.API {
    public init(over messages: Delivery.Messages, now: @escaping @Sendable () -> Time.Instant) {
        self.init(messages: QStash.Messages(over: messages, now: now))
    }
}
