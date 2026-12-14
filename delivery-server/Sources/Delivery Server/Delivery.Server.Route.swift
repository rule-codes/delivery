import Coder
public import Delivery
import Delivery_API
import Delivery_QStash
public import HTTP
public import HTTP_Router
import HTTP_Router_Interface
import Optic
public import Upstash
public import Upstash_QStash

extension Delivery.Server {
    /// What the server serves: one case for each child, read by the child's own router.
    public enum Route {
        /// A call of the publishing API, QStash's.
        case publishing(Upstash.QStash.API.Call)
        /// A call of the accounts API, which the seller calls.
        case selling(Delivery.Accounts.Call)
    }
}

extension Delivery.Server.Route: HTTP.Routable {
    public static var router: some HTTP.Router.`Protocol`<Self> {
        Optic.Case.Coder(Self.publishingCase, absent: .mismatch) {
            Upstash.QStash.API.router
        }
        Optic.Case.Coder(Self.sellingCase, absent: .mismatch) {
            Delivery.Accounts.router
        }
    }
}

extension Delivery.Server.Route {
    static var publishingCase: Optic<Self, Self, Upstash.QStash.API.Call, Upstash.QStash.API.Call>.Prism {
        .init(embed: Self.publishing, extract: { route in
            guard case .publishing(let focus) = route else { return nil }
            return focus
        })
    }

    static var sellingCase: Optic<Self, Self, Delivery.Accounts.Call, Delivery.Accounts.Call>.Prism {
        .init(embed: Self.selling, extract: { route in
            guard case .selling(let focus) = route else { return nil }
            return focus
        })
    }
}
