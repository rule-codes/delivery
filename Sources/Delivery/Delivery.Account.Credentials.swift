extension Delivery.Account {
    /// What an account is handed once: the token it publishes with and its signing secrets. The token is not kept;
    /// only its digest is.
    public struct Credentials: Swift.Hashable, Swift.Sendable {
        public let token: Swift.String
        public let signing: Delivery.Account.Signing

        public init(token: Swift.String, signing: Delivery.Account.Signing) {
            self.token = token
            self.signing = signing
        }
    }
}
