import Byte
import Cardinal
public import Delivery
import HTTP
import IETF_RFC_9110
public import Time
public import Upstash
public import Upstash_QStash

extension Upstash.QStash.Messages {
    public init(over messages: Delivery.Messages, now: @escaping @Sendable () -> Time.Instant) {
        self.init(
            publish: { input throws(Upstash.QStash.Failure) in
                if let name = Upstash.QStash.Unserved.first(in: input.options) {
                    throw .refused(Upstash.QStash.Error(error: "\(name) is not served"), .badRequest)
                }
                guard (input.retries?.count ?? 0) <= Upstash.QStash.Unserved.retries else {
                    throw .refused(Upstash.QStash.Error(error: "Upstash-Retries is over \(Upstash.QStash.Unserved.retries)"), .badRequest)
                }
                guard input.delay.map({ Swift.Int(clamping: $0.seconds) }) ?? 0 <= Upstash.QStash.Unserved.delay else {
                    throw .refused(Upstash.QStash.Error(error: "Upstash-Delay is over \(Upstash.QStash.Unserved.delay) seconds"), .badRequest)
                }
                guard (input.notBefore?.seconds ?? 0) <= Upstash.QStash.Unserved.moment else {
                    throw .refused(Upstash.QStash.Error(error: "Upstash-Not-Before is over \(Upstash.QStash.Unserved.moment)"), .badRequest)
                }
                let destination: Delivery.Destination
                do throws(Delivery.Destination.Refusal) {
                    destination = try Delivery.Destination(input.destination.description)
                } catch {
                    throw .refused(Upstash.QStash.Error(error: "the destination is not a public http or https address"), .badRequest)
                }
                let type = input.type.map { [Delivery.Header(name: "Content-Type", value: $0.description)] } ?? []
                let forward = input.forward.map { Delivery.Header(name: $0.name.description, value: $0.value.text) }
                let due =
                    input.notBefore.map { Time.Instant(secondsSinceUnixEpoch: Swift.Int64($0.seconds)) }
                    ?? input.delay.map { now() + .seconds(Swift.Int(clamping: $0.seconds)) }
                let draft = Delivery.Message.Draft(
                    destination: destination,
                    method: Delivery.Method(rawValue: (input.method ?? .post).description) ?? .post,
                    headers: type + forward,
                    body: input.body,
                    due: due,
                    limit: Cardinal(Swift.UInt(clamping: (input.retries?.count ?? 3) + 1))
                )
                do throws(Delivery.Refusal) {
                    return Upstash.QStash.Published(messageId: .init(rawValue: try await messages.publish(draft: draft).id.text))
                } catch {
                    throw Upstash.QStash.Failure(error)
                }
            },
            get: { input throws(Upstash.QStash.Failure) in
                let detail: Delivery.Message.Detail
                do throws(Delivery.Refusal) {
                    detail = try await messages.message(id: .init(input.id.description))
                } catch {
                    throw Upstash.QStash.Failure(error)
                }
                guard case .waiting = detail.standing else { throw Upstash.QStash.Failure(.notFound) }
                return Upstash.QStash.Message(detail.message)
            },
            cancel: { input throws(Upstash.QStash.Failure) in
                do throws(Delivery.Refusal) {
                    _ = try await messages.cancel(id: .init(input.id.description))
                } catch {
                    throw Upstash.QStash.Failure(error)
                }
                return Upstash.QStash.Cancelled()
            }
        )
    }
}
