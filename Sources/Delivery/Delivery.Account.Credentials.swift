public import JSON
public import JSON_Macros

extension Delivery.Account {
    @Coded
    public struct Credentials: JSON.Coded, Swift.Hashable, Swift.Sendable {
        public let token: Swift.String
        public let signing: Delivery.Account.Signing

        public init(token: Swift.String, signing: Delivery.Account.Signing) {
            self.token = token
            self.signing = signing
        }
    }
}
