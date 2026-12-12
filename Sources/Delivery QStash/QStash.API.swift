public import Delivery
public import HTTP
public import HTTP_Router
import HTTP_Router_Interface
public import IETF_RFC_9110
public import QStash
public import Time

extension QStash.API {
    public init(over messages: Delivery.Messages, keys: QStash.Signature.Keys, now: @escaping @Sendable () -> Time.Instant) {
        self.init(messages: QStash.Messages(over: messages, now: now), keys: QStash.Keys(get: { _ throws(QStash.Failure) in keys }))
    }
}

extension QStash.API {
    /// The answer to any request: the account is the one that holds the request's bearer token, and the request is
    /// answered over that account's messages and signing keys. A request without a known token is answered with 401.
    public static func answer(
        over admission: Delivery.Admission,
        messages: @escaping @Sendable (Delivery.Owner) -> Delivery.Messages,
        now: @escaping @Sendable () -> Time.Instant
    ) -> @Sendable (HTTP.Router.Request) async -> HTTP.Router.Response {
        { request in
            let account: Delivery.Account
            do throws(Delivery.Refusal) {
                guard let token = bearer(of: request) else { return refusal("unauthorized", .unauthorized) }
                account = try await admission.holder(token: token)
            } catch {
                switch error {
                case .notFound: return refusal("unauthorized", .unauthorized)
                default: return refusal("the service is not available", .serviceUnavailable)
                }
            }
            let keys = QStash.Signature.Keys(current: .init(rawValue: account.signing.current), next: .init(rawValue: account.signing.next))
            return await HTTP.answer(request, with: QStash.API(over: messages(account.owner), keys: keys, now: now))
        }
    }

    static func bearer(of request: HTTP.Router.Request) -> Swift.String? {
        guard let value = request.headers[.init(unchecked: "Authorization")].first?.description else { return nil }
        let parts = value.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count == 2, parts[0].lowercased() == "bearer" else { return nil }
        return Swift.String(parts[1])
    }

    static func refusal(_ text: Swift.String, _ status: IETF.RFC.`9110`.Status) -> HTTP.Router.Response {
        var response = HTTP.Router.Response(status: status)
        do throws(HTTP.Router.Error) {
            try QStash.Failure.Refusal().serialize(.refused(QStash.Error(error: text), status), into: &response)
        } catch {
            response.content = nil
        }
        return response
    }
}
