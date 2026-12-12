public import Delivery
public import HTTP
public import HTTP_Router
public import HTTP_Router_Interface

extension Delivery.Refusal: HTTP.Failure {
    public static var refusal: Reply { Reply() }

    public static func unreachable(_ error: any Swift.Error) -> Self { .unavailable }

    public static func unreadable(_ error: HTTP.Router.Error) -> Self { .unavailable }
}
