public import Interface

extension Delivery {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Queue: Queue.Interface, Sendable {
        public protocol Interface {
            func lease(limit: Swift.Int) async throws(Delivery.Refusal) -> [Delivery.Message.Leased]
            func record(message: Delivery.Message.ID, number: Swift.Int, outcome: Delivery.Attempt.Outcome) async throws(Delivery.Refusal) -> Delivery.Attempt
        }
    }
}
