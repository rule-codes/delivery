public import Delivery
public import ISO_9075_Call_Level_Interface
import SQL

extension Delivery.Admission {
    public init(_ database: some ISO.`9075`.Database) {
        self.init(
            holder: { input throws(Delivery.Refusal) in
                try await database.write(Delivery.Ledger.Holder(token: input.token))
            },
            account: { input throws(Delivery.Refusal) in
                try await database.write(Delivery.Ledger.Found(owner: input.owner))
            }
        )
    }
}
