public import Delivery
public import ISO_9075_Call_Level_Interface

extension Delivery.Admission {
    public init<Database: ISO.`9075`.Database>(_ database: Database) {
        let store = Delivery.Store(database)
        typealias Store = Delivery.Store<Database>
        self.init(
            holder: { input throws(Delivery.Refusal) in
                try await store.write { connection throws(ISO.`9075`.Error) in try Store.holder(of: input.token, on: connection) }
            },
            account: { input throws(Delivery.Refusal) in
                try await store.write { connection throws(ISO.`9075`.Error) in try Store.account(of: input.owner, on: connection) }
            }
        )
    }
}
