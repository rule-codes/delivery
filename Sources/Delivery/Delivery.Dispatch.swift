public import Cardinal
public import Interface

extension Delivery {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Dispatch: Dispatch.Interface, Sendable {
        public protocol Interface {
            func pass(limit: Cardinal) async throws(Delivery.Refusal) -> [Delivery.Attempt]
        }
    }
}
