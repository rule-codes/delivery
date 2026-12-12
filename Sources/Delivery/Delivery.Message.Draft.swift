public import Byte
public import Cardinal
public import Time

extension Delivery.Message {
    public struct Draft: Swift.Hashable, Swift.Sendable {
        public let destination: Delivery.Destination
        public let method: Delivery.Method
        public let headers: [Delivery.Header]
        public let body: [Byte]
        public let due: Time.Instant?
        public let limit: Cardinal

        public init(
            destination: Delivery.Destination,
            method: Delivery.Method = .post,
            headers: [Delivery.Header] = [],
            body: [Byte] = [],
            due: Time.Instant? = nil,
            limit: Cardinal = 4
        ) {
            self.destination = destination
            self.method = method
            self.headers = headers
            self.body = body
            self.due = due
            self.limit = limit
        }
    }
}
