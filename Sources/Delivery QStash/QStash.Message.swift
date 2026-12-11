import Byte
public import Delivery
import IETF_RFC_3986
import IETF_RFC_4648
public import QStash
import Time

extension QStash.Message {
    public init(_ message: Delivery.Message) {
        var header: [Swift.String: [Swift.String]] = [:]
        for field in message.headers {
            header[field.name, default: []].append(field.value)
        }
        let text = Swift.String(validating: message.body.map(\.bitPattern), as: Swift.UTF8.self)
        self.init(
            messageId: .init(rawValue: message.id.text),
            url: message.destination.uri.value,
            method: message.method.rawValue,
            header: header,
            body: text,
            bodyBase64: text == nil ? Swift.String.base64(message.body) : nil,
            maxRetries: message.limit - 1,
            notBefore: message.due.seconds * 1000,
            createdAt: message.accepted.seconds * 1000
        )
    }
}
