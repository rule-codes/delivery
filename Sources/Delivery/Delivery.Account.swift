public import Cardinal

extension Delivery {
    public struct Account: Swift.Hashable, Swift.Sendable {
        public let owner: Delivery.Owner
        public let signing: Delivery.Account.Signing
        public let allowance: Cardinal?

        public init(owner: Delivery.Owner, signing: Delivery.Account.Signing, allowance: Cardinal?) {
            self.owner = owner
            self.signing = signing
            self.allowance = allowance
        }
    }
}
