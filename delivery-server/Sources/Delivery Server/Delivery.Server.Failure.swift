public import Delivery

extension Delivery.Server {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case unreadable(Swift.String)
        case missing(Swift.String)
        case unserved(Swift.String)
    }
}

extension Delivery.Server.Failure: Swift.CustomStringConvertible {
    public var description: Swift.String {
        switch self {
        case .unreadable(let what): "\(what) is malformed"
        case .missing(let what): "\(what) is missing"
        case .unserved(let reason): reason
        }
    }
}
