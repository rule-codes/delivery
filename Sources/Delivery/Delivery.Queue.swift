public import Cardinal
public import Interface

extension Delivery {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Queue: Queue.Interface, Sendable {
        public protocol Interface {
            func lease(limit: Cardinal) async throws(Delivery.Refusal) -> [Delivery.Message.Leased]
            func record(message: Delivery.Message.ID, number: Cardinal, outcome: Delivery.Attempt.Outcome) async throws(Delivery.Refusal) -> Delivery.Attempt
        }
    }
}
