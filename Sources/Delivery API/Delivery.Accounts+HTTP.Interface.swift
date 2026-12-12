public import Delivery
public import HTTP
public import HTTP_Router
public import HTTP_Router_Interface
import IETF_RFC_6750
public import IETF_RFC_9110

extension Delivery.Accounts: HTTP.Interface {}

extension Delivery.Accounts {
    public static func answer(
        over accounts: Delivery.Accounts,
        secret: Swift.String
    ) -> @Sendable (HTTP.Router.Request) async -> HTTP.Router.Response {
        { request in
            var request = request
            guard admitted(&request, by: secret) else { return unauthorized }
            return await HTTP.answer(request, with: accounts)
        }
    }

    static func admitted(_ request: inout HTTP.Router.Request, by secret: Swift.String) -> Swift.Bool {
        do throws(HTTP.Router.Error) {
            let given = Swift.Array(try HTTP.Bearer().parse(&request).token.utf8)
            let wanted = Swift.Array(secret.utf8)
            guard !wanted.isEmpty, given.count == wanted.count else { return false }
            return zip(given, wanted).reduce(Swift.UInt8.zero) { $0 | ($1.0 ^ $1.1) } == 0
        } catch {
            return false
        }
    }

    static var unauthorized: HTTP.Router.Response {
        var response = HTTP.Router.Response(status: .unauthorized)
        do throws(HTTP.Router.Error) {
            try Delivery.Refusal.Reply.write("unauthorized", into: &response)
        } catch {
            response.content = nil
        }
        return response
    }
}
