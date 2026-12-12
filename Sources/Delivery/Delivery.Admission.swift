public import Interface

extension Delivery {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Admission: Admission.Interface, Sendable {
        public protocol Interface {
            func holder(token: Swift.String) async throws(Delivery.Refusal) -> Delivery.Account
            func account(owner: Delivery.Owner) async throws(Delivery.Refusal) -> Delivery.Account
        }
    }
}
