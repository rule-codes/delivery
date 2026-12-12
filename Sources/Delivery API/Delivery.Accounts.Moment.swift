public import Coder
public import Delivery
public import HTTP
public import HTTP_Router
public import Time

extension Delivery.Accounts {
    public struct Moment: Swift.Sendable {
        public let name: Swift.String

        public init(_ name: Swift.String) {
            self.name = name
        }
    }
}

extension Delivery.Accounts.Moment: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = Time.Instant

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    var field: HTTP.Query.Field<Swift.Int64> { .init(name) }

    public func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Time.Instant {
        Time.Instant(secondsSinceUnixEpoch: try field.parse(&input))
    }

    public func serialize(_ output: Time.Instant, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        try field.serialize(output.seconds, into: &buffer)
    }
}
