public import Interface

extension Delivery {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Sender: Sender.Interface, Sendable {
        public protocol Interface {
            func send(leased: Delivery.Message.Leased) async -> Delivery.Attempt.Outcome
        }
    }
}
