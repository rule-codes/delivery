import Byte
public import Delivery
import IETF_RFC_3986
import IETF_RFC_4648
import Time
public import Upstash
public import Upstash_QStash

extension Upstash.QStash.Message {
    public init(_ message: Delivery.Message) {
        var header: [Swift.String: [Swift.String]] = [:]
        for field in message.headers {
            header[field.name, default: []].append(field.value)
        }
        let text = Swift.String(validating: message.body.map(\.bitPattern), as: Swift.UTF8.self)
        self.init(
            id: .init(rawValue: message.id.text),
            destination: .init(rawValue: message.destination.uri.value),
            method: message.method.rawValue,
            header: header,
            body: text,
            base64: text == nil ? Swift.String.base64(message.body) : nil,
            maxRetries: message.limit.subtract.saturating(1),
            notBefore: message.due.seconds * 1000,
            createdAt: message.accepted.seconds * 1000
        )
    }
}
