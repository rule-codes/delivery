import Cardinal
import Delivery
import Delivery_SQL
import ISO_9075_Call_Level_Interface
import SQL
import Time

extension Delivery.Ledger {
    struct Failed: Sendable {
        let owner: Delivery.Owner
        let limit: Cardinal
        let skip: Cardinal
    }
}

extension Delivery.Ledger.Failed: SQL.Transaction {
    func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(Delivery.Refusal) -> [Delivery.Message.Detail] {
        let reach = Swift.Int(clamping: skip) &+ Swift.Int(clamping: limit)
        let newest = Delivery.Message.Record.all.of(owner).failed().order { ($0.latest.desc(), $0.id.desc()) }.limit(reach)
        let (found, made) = try Delivery.Refusal.database { () throws(ISO.`9075`.Error) -> ([Delivery.Message.Record], [Delivery.Attempt.Record]) in
            (
                try newest.fetch.all(connection),
                try Delivery.Attempt.Record.all.of(newest.select { $0.id }).order { ($0.message, $0.number) }.fetch.all(connection)
            )
        }
        let records = found.dropFirst(Swift.Int(clamping: skip))
        let attempts = Swift.Dictionary(grouping: made, by: \.message)
        return records.map { Delivery.Message.Detail(message: .init($0), attempts: (attempts[$0.id] ?? []).map(Delivery.Attempt.init)) }
    }
}
