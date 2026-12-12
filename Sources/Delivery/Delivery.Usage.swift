public import Cardinal
public import JSON
public import JSON_Macros

extension Delivery {
    @Coded
    public struct Usage: JSON.Coded, Swift.Hashable, Swift.Sendable {
        public let attempts: Cardinal

        public init(attempts: Cardinal) {
            self.attempts = attempts
        }
    }
}
