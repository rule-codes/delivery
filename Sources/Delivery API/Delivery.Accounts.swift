public import Cardinal
import Coder
public import Delivery
public import HTTP
public import HTTP_Router
public import Time

extension Delivery.Accounts {
    public static var allowance: some HTTP.Router.`Protocol`<Cardinal?> {
        HTTP.Query.Field<Swift.UInt>.Optional("allowance").map(
            to: { $0.map { Cardinal($0) } },
            from: { $0.map { Swift.UInt(Swift.Int(clamping: $0)) } }
        )
    }

    public static func moment(_ name: Swift.String) -> some HTTP.Router.`Protocol`<Time.Instant> {
        HTTP.Query.Field<Swift.Int64>(name).map(
            to: { Time.Instant(secondsSinceUnixEpoch: $0) },
            from: { $0.seconds }
        )
    }
}
