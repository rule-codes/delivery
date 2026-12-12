public import Delivery
import IETF_RFC_3986
public import QStash
public import Time

extension QStash.Signature {
    /// The headers QStash adds to one attempt: the signature, the message's id and the number of earlier attempts.
    ///
    /// The signature is made for this attempt at `moment`, over the destination as it was published and the body as it
    /// is sent. Nil when the signature cannot be made.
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
