public import Delivery
public import QStash
public import Time

extension QStash.API {
    public init(over messages: Delivery.Messages, keys: QStash.Signature.Keys, now: @escaping @Sendable () -> Time.Instant) {
        self.init(messages: QStash.Messages(over: messages, now: now), keys: QStash.Keys(get: { _ throws(QStash.Failure) in keys }))
    }
}
