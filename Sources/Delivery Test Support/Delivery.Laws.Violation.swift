public import Delivery

extension Delivery.Laws {
    public struct Violation: Swift.Hashable, Swift.Sendable {
        public let law: Swift.String
        public let expected: Swift.String
        public let actual: Swift.String
    }
}

extension Delivery.Laws.Violation: Swift.CustomStringConvertible {
    public var description: Swift.String { "\(law): expected \(expected), got \(actual)" }
}
