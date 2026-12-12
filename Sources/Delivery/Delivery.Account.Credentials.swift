extension Delivery.Account {
    public struct Credentials: Swift.Hashable, Swift.Sendable {
        public let token: Swift.String
        public let signing: Delivery.Account.Signing

        public init(token: Swift.String, signing: Delivery.Account.Signing) {
            self.token = token
            self.signing = signing
        }
    }
}
