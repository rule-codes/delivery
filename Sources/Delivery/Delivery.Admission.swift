public import Interface

extension Delivery {
    /// What a host must be able to find before it answers or signs: the account a token belongs to, and an owner's
    /// account.
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Admission: Admission.Interface, Sendable {
        public protocol Interface {
            func holder(token: Swift.String) async throws(Delivery.Refusal) -> Delivery.Account
            func account(owner: Delivery.Owner) async throws(Delivery.Refusal) -> Delivery.Account
        }
    }
}
