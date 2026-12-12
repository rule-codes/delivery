import Byte
public import Delivery
public import HTTP
public import HTTP_Client
public import HTTP_Client_Public
import IETF_RFC_3986
import IETF_RFC_9110

extension Delivery.Sender {
    public init(
        over client: HTTP.Client.Public,
        signing: @escaping @Sendable (Delivery.Message.Leased) async -> [Delivery.Header]? = { _ in [] }
    ) {
        self.init(
            send: { input in
                let message = input.leased.message
                guard let signed = await signing(input.leased) else { return .unreachable }
                let names = Swift.Set(signed.map { $0.name.lowercased() })
                var fields: [IETF.RFC.`9110`.Field] = []
                for header in message.headers.filter({ !names.contains($0.name.lowercased()) }) + signed {
                    do throws(IETF.RFC.`9110`.Field.Error) {
                        fields.append(try IETF.RFC.`9110`.Field(name: header.name, value: header.value))
                    } catch {
                        return .unreachable
                    }
                }
                do throws(HTTP.Client.Public.Error) {
                    try await client.admit(message.destination.uri)
                } catch {
                    return .unreachable
                }
                let request = IETF.RFC.`9110`.Message.Request<[Byte]>(
                    method: IETF.RFC.`9110`.Method(rawValue: message.method.rawValue),
                    target: .resource(message.destination.uri.settingFragment(nil)),
                    headers: IETF.RFC.`9110`.Message.Headers(fields),
                    content: message.body
                )
                do throws(HTTP.Client.Error) {
                    return .answered(status: try await client.client.send(request).status.code)
                } catch {
                    return .unreachable
                }
            }
        )
    }
}
