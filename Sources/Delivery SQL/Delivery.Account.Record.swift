package import Cardinal
public import Delivery
public import SQL
import SQL_Macros

extension Delivery.Account {
    @Table("accounts")
    public struct Record: SQL::SQL.Table, Swift.Equatable, Swift.Sendable {
        public let owner: Swift.String
        public let token: Swift.String
        public let current: Swift.String
        public let next: Swift.String
        public let allowance: Swift.Int?
        public let opened: Swift.Int

        package init(owner: Delivery.Owner, token: Swift.String, signing: Delivery.Account.Signing, allowance: Cardinal?, opened: Swift.Int) {
            self.owner = owner.name
            self.token = token
            self.current = signing.current
            self.next = signing.next
            self.allowance = allowance.map(Swift.Int.init(clamping:))
            self.opened = opened
        }
    }
}

extension Delivery.Account {
    package init(_ record: Record) {
        self.init(owner: .init(record.owner), signing: .init(current: record.current, next: record.next), allowance: record.allowance.map { Cardinal(Swift.UInt(clamping: $0)) })
    }
}

extension Delivery.Account.Record {
    package static func of(_ owner: Delivery.Owner) -> SQL.Where<Self> {
        Self.where { $0.owner.eq(owner.name) }
    }

    package static func holding(_ token: Swift.String) -> SQL.Where<Self> {
        Self.where { $0.token.eq(token) }
    }

    package static func limiting(_ owner: Delivery.Owner, allowance: Cardinal?) -> some SQL.Statement<()> {
        Self.where { $0.owner.eq(owner.name) }.update { $0.allowance = #bind(allowance.map(Swift.Int.init(clamping:))) }
    }

    package static func renewing(_ owner: Delivery.Owner, token: Swift.String) -> some SQL.Statement<()> {
        Self.where { $0.owner.eq(owner.name) }.update { $0.token = #bind(token) }
    }
}
