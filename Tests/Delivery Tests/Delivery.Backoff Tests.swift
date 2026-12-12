import Cardinal
import Delivery
import Testing

@Suite struct `Delivery.Backoff Tests` {
    @Test func `the wait doubles after each attempt, up to the ceiling`() {
        let backoff = Delivery.Backoff(first: 10, ceiling: 70)
        #expect(([1, 2, 3, 4, 5, 6] as [Cardinal]).map { Delivery.Backoff.delay(after: $0, in: backoff) } == [10, 20, 40, 70, 70, 70])
    }

    @Test func `the standard wait is ten seconds first and at most an hour`() {
        #expect(Delivery.Backoff.delay(after: 1, in: .standard) == 10)
        #expect(Delivery.Backoff.delay(after: 40, in: .standard) == 3600)
    }
}
