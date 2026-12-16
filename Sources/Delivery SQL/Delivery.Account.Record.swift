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

extension SQL.Where where From == Delivery.Account.Record {
    package func of(_ owner: Delivery.Owner) -> Self {
        self.where { $0.owner.eq(owner.name) }
    }

    package func holding(_ token: Swift.String) -> Self {
        self.where { $0.token.eq(token) }
    }

    package func held() -> SQL.UpdateOf<From> {
        update { $0.token = $0.token }
    }

    package func limit(to allowance: Cardinal?) -> SQL.UpdateOf<From> {
        update { $0.allowance = #bind(allowance.map(Swift.Int.init(clamping:))) }
    }

    package func renew(_ token: Swift.String) -> SQL.UpdateOf<From> {
        update { $0.token = #bind(token) }
    }
}
