public import Interface
public import Time

extension Delivery {
    /// What the party that sells the service may ask about its customers.
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Accounts: Accounts.Interface, Sendable {
        public protocol Interface {
            func open(owner: Delivery.Owner, allowance: Swift.Int?) async throws(Delivery.Refusal) -> Delivery.Account.Credentials
            func renew(owner: Delivery.Owner) async throws(Delivery.Refusal) -> Delivery.Account.Credentials
            func usage(owner: Delivery.Owner, from: Time.Instant, to: Time.Instant) async throws(Delivery.Refusal) -> Delivery.Usage
        }
    }
}
