public import Delivery
public import ISO_9075_Call_Level_Interface
public import SQL

extension Delivery.Refusal: SQL.Failure {
    public init(_ error: ISO.`9075`.Error) {
        self = .unavailable
    }
}
