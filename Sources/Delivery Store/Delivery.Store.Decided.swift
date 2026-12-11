public import Delivery

extension Delivery.Store {
    public enum Decided<Value: Sendable>: Sendable {
        case answered(Value)
        case refused(Delivery.Refusal)
    }
}
