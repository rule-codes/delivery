extension Delivery {
    /// One customer of the service: who owns its messages, the keys its deliveries are signed with, and how many
    /// attempts a day it may use. No allowance is no limit.
    public struct Account: Swift.Hashable, Swift.Sendable {
        public let owner: Delivery.Owner
        public let signing: Delivery.Account.Signing
        public let allowance: Swift.Int?

        public init(owner: Delivery.Owner, signing: Delivery.Account.Signing, allowance: Swift.Int?) {
            self.owner = owner
            self.signing = signing
            self.allowance = allowance
        }
    }
}
