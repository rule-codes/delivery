public import Delivery

extension Delivery.Dispatch {
    public init(queue: Delivery.Queue, sender: Delivery.Sender) {
        self.init(
            pass: { input throws(Delivery.Refusal) in
                var attempts: [Delivery.Attempt] = []
                for leased in try await queue.lease(limit: input.limit) {
                    let outcome = await sender.send(leased: leased)
                    attempts.append(try await queue.record(message: leased.message.id, number: leased.number, outcome: outcome))
                }
                return attempts
            }
        )
    }
}
