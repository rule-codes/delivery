public import Cardinal
public import JSON
public import JSON_Macros

extension Delivery.Account {
    @Coded(nulls: .omitted)
    public struct Limit: JSON.Coded, Swift.Hashable, Swift.Sendable {
        public let allowance: Cardinal?

        public init(allowance: Cardinal?) {
            self.allowance = allowance
        }
    }
}
