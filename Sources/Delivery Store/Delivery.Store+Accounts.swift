import Byte
public import Delivery
import Delivery_SQL
import FIPS_180_4
public import ISO_9075_Call_Level_Interface
import SQL
public import Time

extension Delivery.Store {
    /// The seconds in a day; an allowance counts the attempts of one day in UTC.
    public static var day: Swift.Int { 86_400 }

    /// What is kept of a token: its SHA-256 digest in hexadecimal.
    public static func digest(of token: Swift.String) -> Swift.String {
        NIST.FIPS.`180`.`4`.SHA256.digest(token.utf8.map(Byte.init(bitPattern:))).hex
    }

    public static func open(
        _ credentials: Delivery.Account.Credentials,
        for owner: Delivery.Owner,
        allowance: Swift.Int?,
        at moment: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Account.Credentials> {
        guard !owner.name.isEmpty, !credentials.token.isEmpty else { return .refused(.unreadable("an account has an owner and a token")) }
        guard (allowance ?? 0) >= 0 else { return .refused(.unreadable("an allowance is not negative")) }
        guard try Delivery.Account.Record.of(owner).fetch.one(connection) == nil else { return .refused(.unreadable("the account exists")) }
        let record = Delivery.Account.Record(
            owner: owner,
            token: digest(of: credentials.token),
            signing: credentials.signing,
            allowance: allowance,
            opened: seconds(moment)
        )
        try Delivery.Account.Record.insertion(record).execute(connection)
        return .answered(credentials)
    }

    public static func renew(
        _ token: Swift.String,
        for owner: Delivery.Owner,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Decided<Delivery.Account.Credentials> {
        guard !token.isEmpty else { return .refused(.unreadable("an account has an owner and a token")) }
        guard let record = try Delivery.Account.Record.of(owner).fetch.one(connection) else { return .refused(.notFound) }
        try Delivery.Account.Record.renewing(owner, token: digest(of: token)).execute(connection)
        return .answered(.init(token: token, signing: Delivery.Account(record).signing))
    }

    public static func usage(
        of owner: Delivery.Owner,
        from start: Time.Instant,
        to end: Time.Instant,
        on connection: borrowing some Connection
    ) throws(ISO.`9075`.Error) -> Delivery.Usage {
        Delivery.Usage(attempts: try Delivery.Attempt.Record.used(by: owner, from: seconds(start), to: seconds(end)).fetch.one(connection) ?? 0)
    }

    public static func holder(of token: Swift.String, on connection: borrowing some Connection) throws(ISO.`9075`.Error) -> Decided<Delivery.Account> {
        guard let record = try Delivery.Account.Record.holding(digest(of: token)).fetch.one(connection) else { return .refused(.notFound) }
        return .answered(Delivery.Account(record))
    }

    public static func account(of owner: Delivery.Owner, on connection: borrowing some Connection) throws(ISO.`9075`.Error) -> Decided<Delivery.Account> {
        guard let record = try Delivery.Account.Record.of(owner).fetch.one(connection) else { return .refused(.notFound) }
        return .answered(Delivery.Account(record))
    }

    /// Whether `owner` has used its allowance for the day of `moment`. An owner without an account has no allowance.
    static func exhausted(_ owner: Delivery.Owner, at moment: Time.Instant, on connection: borrowing some Connection) throws(ISO.`9075`.Error) -> Swift.Bool {
        guard let allowance = try Delivery.Account.Record.of(owner).fetch.one(connection)?.allowance else { return false }
        let start = seconds(moment) / day * day
        return try Delivery.Attempt.Record.used(by: owner, from: start, to: start + day).fetch.one(connection) ?? 0 >= allowance
    }
}
