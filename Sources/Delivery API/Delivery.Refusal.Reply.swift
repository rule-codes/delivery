import Byte
public import Coder
public import Delivery
public import HTTP
public import HTTP_Router
public import IETF_RFC_9110
import JSON

extension Delivery.Refusal {
    public struct Reply: Swift.Sendable {
        public init() {}
    }
}

extension Delivery.Refusal.Reply: Coding {
    public typealias Input = HTTP.Router.Response

    public typealias Output = Delivery.Refusal

    public typealias Buffer = HTTP.Router.Response

    public typealias Failure = HTTP.Router.Error

    public typealias Body = Never

    public func parse(_ input: inout HTTP.Router.Response) throws(HTTP.Router.Error) -> Delivery.Refusal {
        guard input.status.isClientError || input.status.isServerError else { throw .mismatch }
        let stated: Delivery.Refusal.Reason?
        do throws(JSON.Error) {
            stated = try input.content.map { content throws(JSON.Error) in try Delivery.Refusal.Reason.coder.parse(content.span) }
        } catch {
            stated = nil
        }
        input.content = nil
        return switch input.status {
        case .notFound: .notFound
        case .badRequest: .unreadable(stated?.error ?? "")
        case .conflict: .settled
        case Self.exhausted: .exhausted
        default: .unavailable
        }
    }

    public func serialize(_ output: Delivery.Refusal, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        switch output {
        case .notFound:
            buffer.status = .notFound
            try Self.write("not found", into: &buffer)

        case .unreadable(let text):
            buffer.status = .badRequest
            try Self.write(text, into: &buffer)

        case .settled:
            buffer.status = .conflict
            try Self.write("settled", into: &buffer)

        case .exhausted:
            buffer.status = Self.exhausted
            try Self.write("the daily message limit is reached", into: &buffer)

        case .unavailable:
            buffer.status = .serviceUnavailable
            try Self.write("the service is not available", into: &buffer)
        }
    }

    static let exhausted = IETF.RFC.`9110`.Status(429)

    static func write(_ text: Swift.String, into buffer: inout HTTP.Router.Response) throws(HTTP.Router.Error) {
        var bytes: [Swift.UInt8] = []
        do throws(JSON.Error) {
            try Delivery.Refusal.Reason.coder.serialize(Delivery.Refusal.Reason(error: text), into: &bytes)
        } catch {
            throw .unprintable
        }
        buffer.headers.remove(.contentType)
        buffer.headers.append(HTTP.Field(name: .contentType, value: .init(unchecked: "application/json")))
        buffer.content = bytes.map(Byte.init(bitPattern:))
    }
}
