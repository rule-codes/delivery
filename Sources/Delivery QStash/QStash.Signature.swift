public import Delivery
import IETF_RFC_3986
public import QStash
public import Time

extension QStash.Signature {
    public static func headers(
        for leased: Delivery.Message.Leased,
        key: QStash.Signature.Key,
        moment: Time.Instant
    ) -> [Delivery.Header]? {
        let message = leased.message
        let claims = QStash.Signature.Claims(
            destination: message.destination.uri.value,
            body: message.body,
            moment: moment.seconds,
            id: "\(message.id.text).\(leased.number)"
        )
        guard let signature = QStash.Signature(claims, key: key) else { return nil }
        return [
            Delivery.Header(name: "Upstash-Signature", value: signature.token),
            Delivery.Header(name: "Upstash-Message-Id", value: message.id.text),
            Delivery.Header(name: "Upstash-Retried", value: "\(leased.number - 1)"),
        ]
    }
}

extension QStash.Signature {
    /// The signing of a sender: each attempt is signed with the current key of the message's owner. An owner without
    /// an account gives nothing, so the attempt is not sent.
    public static func signing(
        over admission: Delivery.Admission,
        now: @escaping @Sendable () -> Time.Instant
    ) -> @Sendable (Delivery.Message.Leased) async -> [Delivery.Header]? {
        { leased in
            do throws(Delivery.Refusal) {
                let account = try await admission.account(owner: leased.owner)
                return headers(for: leased, key: .init(rawValue: account.signing.current), moment: now())
            } catch {
                return nil
            }
        }
    }
}
