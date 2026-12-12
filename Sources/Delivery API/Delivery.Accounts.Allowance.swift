public import Cardinal
public import Coder
public import Delivery
public import HTTP
public import HTTP_Router

extension Delivery.Accounts {
    public struct Allowance: Swift.Sendable {
        public init() {}
    }
}

extension Delivery.Accounts.Allowance: Coding {
    public typealias Input = HTTP.Router.Request

    public typealias Output = Cardinal?

    public typealias Buffer = HTTP.Router.Request

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    static var field: HTTP.Query.Field<Swift.UInt>.Optional { .init("allowance") }

    public func parse(_ input: inout HTTP.Router.Request) throws(HTTP.Router.Error) -> Cardinal? {
        try Self.field.parse(&input).map { Cardinal($0) }
    }

    public func serialize(_ output: Cardinal?, into buffer: inout HTTP.Router.Request) throws(HTTP.Router.Error) {
        try Self.field.serialize(output.map { Swift.UInt(Swift.Int(clamping: $0)) }, into: &buffer)
    }
}
