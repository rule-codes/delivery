public import Delivery
public import HTTP
import HTTP_Router
public import HTTP_Router_Interface
public import HTTP_Router_JSON
import IETF_RFC_9110

extension Delivery.Accounts.Limit: HTTP.Operation {
    public static var route: HTTP.Route<Input> {
        .put
        "accounts"
        \.owner
        "allowance"
        Delivery.Accounts.Allowance()
    }
}
