import Byte_Test_Support
public import Delivery
import Delivery_Dispatch
public import Delivery_Store
import Synchronization
import Time_Test_Support

extension Delivery {
    public enum Laws {}
}

extension Delivery.Laws {
    static func moment(_ seconds: Swift.Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

    static func refusal<Value, Failure: Swift.Error>(_ ask: () async throws(Failure) -> Value) async -> Failure? {
        do throws(Failure) {
            _ = try await ask()
            return nil
        } catch {
            return error
        }
    }

    public static func violations<Database>(
        of store: Delivery.Store<Database>
    ) async throws(Delivery.Refusal) -> [Violation] {
        var violations: [Violation] = []
        func expect<Value: Swift.Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
            if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
        }
        let database = store.database
        for _ in 1...2 {
            if let error = await refusal(store.install) {
                return [.init(law: "the schema installs, twice as once", expected: "no error", actual: "\(error)")]
            }
        }
        let backoff = Delivery.Backoff(first: 10, ceiling: 25)
        func messages(_ seconds: Swift.Int64, _ owner: Swift.String = "a", name: Swift.String = "") -> Delivery.Messages {
            Delivery.Messages(database, owner: .init(owner), now: { moment(seconds) }, name: { .init(name) })
        }
        func queue(_ seconds: Swift.Int64) -> Delivery.Queue { Delivery.Queue(database, backoff: backoff, now: { moment(seconds) }) }
        let destination: Delivery.Destination
        do throws(Delivery.Destination.Refusal) {
            destination = try Delivery.Destination("https://example.com/hook")
        } catch {
            return [.init(law: "a public https address is a destination", expected: "no error", actual: "\(error)")]
        }
        let headers = [Delivery.Header(name: "Content-Type", value: "application/json"), Delivery.Header(name: "X-Note", value: "a: b")]
        let body: [Byte] = [Swift.UInt8]([0x7B, 0x7D, 0x00, 0xFF]).map { Byte(bitPattern: $0) }

        expect("an owner with no messages has none that failed", try await messages(100).failed(limit: 10, skip: 0), [])
        expect("an empty queue leases nothing", try await queue(100).lease(limit: 10), [])

        let first = try await messages(100, name: "m1").publish(draft: .init(destination: destination, headers: headers, body: body, limit: 3))
        expect(
            "a message is kept as it was accepted, due at once",
            first,
            .init(id: .init("m1"), destination: destination, method: .post, headers: headers, body: body, due: moment(100), limit: 3, accepted: moment(100), cancelled: nil)
        )
        expect("a message reads back as it was accepted", try await messages(101).message(id: first.id).message, first)
        expect("a message with no attempt waits from its due moment", try await messages(101).message(id: first.id).standing, .waiting(due: moment(100)))
        expect("another owner does not find the message", await refusal { () async throws(Delivery.Refusal) in try await messages(101, "b").message(id: first.id) }, .notFound)
        expect("another owner cannot cancel the message", await refusal { () async throws(Delivery.Refusal) in try await messages(101, "b").cancel(id: first.id) }, .notFound)
        expect(
            "a message with no attempt allowed is refused",
            await refusal { () async throws(Delivery.Refusal) in try await messages(101, name: "m0").publish(draft: .init(destination: destination, limit: 0)) },
            .unreadable("a message has at least one attempt")
        )
        expect("a refused message is not kept", await refusal { () async throws(Delivery.Refusal) in try await messages(101).message(id: .init("m0")) }, .notFound)

        let later = try await messages(102, name: "m2").publish(draft: .init(destination: destination, due: moment(500), limit: 1))
        expect("a message with a later moment is due then", later.due, moment(500))
        expect("a message that is not due is not leased", try await queue(110).lease(limit: 10).map(\.message.id), [first.id])
        expect("a leased message is not leased again while it is held", try await queue(120).lease(limit: 10), [])
        expect("a hold ends by itself, and the attempt keeps its number", try await queue(170).lease(limit: 10), [.init(message: first, owner: .init("a"), number: 1)])

        expect(
            "an attempt that is not the next one is refused",
            await refusal { () async throws(Delivery.Refusal) in try await queue(171).record(message: first.id, number: 2, outcome: .unreachable) },
            .unreadable("attempt 2 is not the next attempt of this message")
        )
        expect("a refused attempt is not kept", try await messages(171).message(id: first.id).attempts, [])
        expect(
            "an attempt of a message that is not kept is not found",
            await refusal { () async throws(Delivery.Refusal) in try await queue(171).record(message: .init("none"), number: 1, outcome: .unreachable) },
            .notFound
        )

        let one = try await queue(180).record(message: first.id, number: 1, outcome: .unreachable)
        expect("an attempt that failed sets the next moment by the backoff", one, .init(message: first.id, number: 1, at: moment(180), outcome: .unreachable, next: moment(190)))
        expect("a message whose attempt failed waits until the next moment", try await messages(181).message(id: first.id).standing, .waiting(due: moment(190)))
        expect("a recorded attempt lets the message go, but not before its next moment", try await queue(189).lease(limit: 10), [])
        expect("a message is leased again from its next moment, for the next attempt", try await queue(190).lease(limit: 10), [.init(message: first, owner: .init("a"), number: 2)])
        let two = try await queue(191).record(message: first.id, number: 2, outcome: .answered(status: 503))
        expect("the wait doubles after each attempt", two.next, moment(211))
        expect("no message is leased beyond the limit asked", try await queue(600).lease(limit: 1).map(\.message.id), [first.id])
        let three = try await queue(601).record(message: first.id, number: 3, outcome: .answered(status: 500))
        expect("the last attempt allowed sets no next moment", three.next, nil)
        expect("a message whose last attempt failed has failed", try await messages(602).message(id: first.id).standing, .failed(at: moment(601)))
        expect("a failed message is listed with its attempts, oldest first", try await messages(602).failed(limit: 10, skip: 0).map(\.attempts), [[one, two, three]])
        expect("another owner's failed messages are not listed", try await messages(602, "b").failed(limit: 10, skip: 0), [])
        expect("a failed message is not leased", try await queue(700).lease(limit: 10).map(\.message.id), [later.id])
        expect("a failed list holds no more than the limit asked", try await messages(602).failed(limit: 0, skip: 0), [])
        expect("a failed list skips the messages asked", try await messages(602).failed(limit: 10, skip: 1), [])
        expect("a failed message cannot be cancelled", await refusal { () async throws(Delivery.Refusal) in try await messages(700).cancel(id: first.id) }, .settled)
        expect(
            "an attempt after the last one is refused",
            await refusal { () async throws(Delivery.Refusal) in try await queue(700).record(message: first.id, number: 4, outcome: .unreachable) },
            .unreadable("attempt 4 is not the next attempt of this message")
        )

        let done = try await queue(701).record(message: later.id, number: 1, outcome: .answered(status: 204))
        expect("a success sets no next moment", done.next, nil)
        expect("a message that met success is delivered", try await messages(702).message(id: later.id).standing, .delivered(at: moment(701)))
        expect("a delivered message has not failed", try await messages(702).failed(limit: 10, skip: 0).map(\.message.id), [first.id])
        expect("a delivered message cannot be sent again", await refusal { () async throws(Delivery.Refusal) in try await messages(702, name: "m9").resend(id: later.id) }, .settled)

        let copy = try await messages(800, name: "m3").resend(id: first.id)
        expect(
            "a failed message is sent again as a copy, due at once",
            copy,
            .init(id: .init("m3"), destination: destination, method: .post, headers: headers, body: body, due: moment(800), limit: 3, accepted: moment(800), cancelled: nil)
        )
        expect(
            "a name that a message has is not given twice",
            await refusal { () async throws(Delivery.Refusal) in try await messages(801, "b", name: "m3").publish(draft: .init(destination: destination)) },
            .unavailable
        )
        let cancelled = try await messages(810).cancel(id: copy.id)
        expect("a cancelled message stands as cancelled", cancelled.standing, .cancelled(at: moment(810)))
        expect("a cancelled message is not leased", try await queue(900).lease(limit: 10), [])
        expect("a cancelled message cannot be cancelled again", await refusal { () async throws(Delivery.Refusal) in try await messages(900).cancel(id: copy.id) }, .settled)

        let fourth = try await messages(1000, name: "m4").publish(draft: .init(destination: destination, method: .put, limit: 2))
        let fifth = try await messages(1001, name: "m5").publish(draft: .init(destination: destination, limit: 2))
        let sender = Delivery.Sender(send: { input in input.leased.message.id == fourth.id ? .answered(status: 200) : .unreachable })
        let passed = try await Delivery.Dispatch(queue: queue(1010), sender: sender).pass(limit: 10)
        expect(
            "a pass makes one attempt for each due message, the one due first first, and keeps what the sender met",
            passed,
            [
                .init(message: fourth.id, number: 1, at: moment(1010), outcome: .answered(status: 200), next: nil),
                .init(message: fifth.id, number: 1, at: moment(1010), outcome: .unreachable, next: moment(1020)),
            ]
        )
        expect("a pass with nothing due makes no attempt", try await Delivery.Dispatch(queue: queue(1011), sender: sender).pass(limit: 10), [])
        return violations + (try await accounts(of: store)) + (try await leases(of: store))
    }
}

extension Delivery.Laws {
    public static func accounts<Database>(
        of store: Delivery.Store<Database>
    ) async throws(Delivery.Refusal) -> [Violation] {
        var violations: [Violation] = []
        func expect(_ law: Swift.String, _ holds: Swift.Bool) {
            if !holds { violations.append(.init(law: law, expected: "true", actual: "false")) }
        }
        let database = store.database
        let day: Swift.Int64 = 86_400 * 30_000
        let made = Atomic(0)
        func accounts(_ seconds: Swift.Int64) -> Delivery.Accounts {
            Delivery.Accounts(
                database,
                now: { moment(seconds) },
                secret: { "law_\(made.add(1, ordering: .relaxed).newValue)" }
            )
        }
        func messages(_ seconds: Swift.Int64, _ owner: Delivery.Owner, name: Swift.String) -> Delivery.Messages {
            Delivery.Messages(database, owner: owner, now: { moment(seconds) }, name: { .init(name) })
        }
        let admission = Delivery.Admission(database)
        let (first, second, nobody) = (Delivery.Owner("law_first"), Delivery.Owner("law_second"), Delivery.Owner("law_nobody"))
        let destination: Delivery.Destination
        do throws(Delivery.Destination.Refusal) {
            destination = try Delivery.Destination("https://example.com/hook")
        } catch {
            return [.init(law: "a public https address is a destination", expected: "no error", actual: "\(error)")]
        }

        let opened = try await accounts(day).open(owner: first, allowance: 1)
        let signing = Delivery.Account.Signing(current: "law_2", next: "law_3")
        expect("an opened account gets the token and the signing secrets that were made, in that order", opened == .init(token: "law_1", signing: signing))
        expect("the account that holds a token is found by it", try await admission.holder(token: opened.token) == .init(owner: first, signing: signing, allowance: 1))
        expect("an account is found by its owner", try await admission.account(owner: first) == .init(owner: first, signing: signing, allowance: 1))
        expect("a token that no account holds finds none", await refusal { () async throws(Delivery.Refusal) in try await admission.holder(token: "law_none") } == .notFound)
        expect("a signing secret is no token", await refusal { () async throws(Delivery.Refusal) in try await admission.holder(token: signing.current) } == .notFound)
        expect("an owner without an account has none", await refusal { () async throws(Delivery.Refusal) in try await admission.account(owner: nobody) } == .notFound)
        expect(
            "an owner has one account",
            await refusal { () async throws(Delivery.Refusal) in try await accounts(day).open(owner: first, allowance: nil) } == .unreadable("the account exists")
        )
        expect("a refused opening changes nothing", try await admission.holder(token: opened.token).allowance == 1)
        _ = try await accounts(day).open(owner: second, allowance: nil)
        expect("an account without an allowance has none", try await admission.account(owner: second).allowance == nil)

        expect("an allowance can be set to none and back", try await accounts(day).limit(owner: first, allowance: nil) == .init(allowance: nil))
        expect("an account whose allowance was taken away has none", try await admission.account(owner: first).allowance == nil)
        expect("a new allowance is the account's allowance", try await accounts(day).limit(owner: first, allowance: 1) == .init(allowance: 1))
        expect("the allowance set is the one kept", try await admission.account(owner: first).allowance == 1)
        expect("an owner without an account has no allowance to set", await refusal { () async throws(Delivery.Refusal) in try await accounts(day).limit(owner: nobody, allowance: 1) } == .notFound)

        let renewed = try await accounts(day + 1).renew(owner: first)
        expect("a renewed account gets a new token and keeps its signing secrets", renewed.token != opened.token && renewed.signing == signing)
        expect("the token before a renewal holds no account", await refusal { () async throws(Delivery.Refusal) in try await admission.holder(token: opened.token) } == .notFound)
        expect("the renewed token holds the account", try await admission.holder(token: renewed.token).owner == first)
        expect("an owner without an account cannot renew", await refusal { () async throws(Delivery.Refusal) in try await accounts(day + 1).renew(owner: nobody) } == .notFound)

        let span = (from: moment(day), to: moment(day + 86_400))
        expect("an account with no attempt has used nothing", try await accounts(day + 2).usage(owner: first, from: span.from, to: span.to) == .init(attempts: 0))
        let message = try await messages(day + 10, first, name: "law_m1").publish(draft: .init(destination: destination, limit: 1))
        let queue = Delivery.Queue(database, now: { moment(day + 20) })
        _ = try await queue.lease(limit: 100)
        _ = try await queue.record(message: message.id, number: 1, outcome: .unreachable)
        expect("one attempt is one unit of usage, a failed one included", try await accounts(day + 30).usage(owner: first, from: span.from, to: span.to) == .init(attempts: 1))
        expect("usage is counted in its span only", try await accounts(day + 30).usage(owner: first, from: span.to, to: moment(day + 2 * 86_400)) == .init(attempts: 0))
        expect("another owner's attempts are not counted", try await accounts(day + 30).usage(owner: second, from: span.from, to: span.to) == .init(attempts: 0))
        expect(
            "an account that used its allowance for the day cannot publish",
            await refusal { () async throws(Delivery.Refusal) in try await messages(day + 40, first, name: "law_m2").publish(draft: .init(destination: destination)) } == .exhausted
        )
        expect("a refused publish is not kept", await refusal { () async throws(Delivery.Refusal) in try await messages(day + 40, first, name: "").message(id: .init("law_m2")) } == .notFound)
        expect(
            "the allowance is new on the next day",
            await refusal { () async throws(Delivery.Refusal) in try await messages(day + 86_400, first, name: "law_m3").publish(draft: .init(destination: destination)) } == nil
        )

        let racing = Delivery.Owner("law_racing")
        _ = try await accounts(day).open(owner: racing, allowance: 1)
        let (left, right) = (messages(day + 50, racing, name: "law_r1"), messages(day + 50, racing, name: "law_r2"))
        async let one = refusal { () async throws(Delivery.Refusal) in try await left.publish(draft: .init(destination: destination)) }
        async let two = refusal { () async throws(Delivery.Refusal) in try await right.publish(draft: .init(destination: destination)) }
        let outcomes = await [one, two]
        expect(
            "two publishes at the same moment do not both take the last place of an allowance",
            outcomes.contains(nil) && outcomes.contains(.exhausted)
        )
        return violations
    }
}

extension Delivery.Laws {
    public static func leases<Database>(
        of store: Delivery.Store<Database>
    ) async throws(Delivery.Refusal) -> [Violation] {
        let database = store.database
        let owner = Delivery.Owner("law_lease")
        let start: Swift.Int64 = 86_400 * 40_000
        let (rounds, size) = (40, 16)
        let destination: Delivery.Destination
        do throws(Delivery.Destination.Refusal) {
            destination = try Delivery.Destination("https://example.com/hook")
        } catch {
            return [.init(law: "a public https address is a destination", expected: "no error", actual: "\(error)")]
        }
        func lease(_ queue: Delivery.Queue) async -> Swift.Result<[Delivery.Message.Leased], Delivery.Refusal> {
            do throws(Delivery.Refusal) {
                return .success(try await queue.lease(limit: 1_000))
            } catch {
                return .failure(error)
            }
        }
        var twice: Swift.Set<Swift.String> = []
        var missed: Swift.Set<Swift.String> = []
        for round in 0..<rounds {
            let seconds = start + Swift.Int64(round) * 1_000
            var published: Swift.Set<Swift.String> = []
            for index in 0..<size {
                let name = "law_lease_\(round)_\(index)"
                let messages = Delivery.Messages(database, owner: owner, now: { moment(seconds) }, name: { .init(name) })
                published.insert(try await messages.publish(draft: .init(destination: destination, limit: 1)).id.text)
            }
            let queue = Delivery.Queue(database, now: { moment(seconds) })
            async let first = lease(queue)
            async let second = lease(queue)
            let (one, two) = await (first, second)
            let ids = try one.get().map(\.message.id.text) + (try two.get().map(\.message.id.text))
            let ours = ids.filter(published.contains)
            twice.formUnion(Swift.Dictionary(grouping: ours) { $0 }.filter { $0.value.count > 1 }.keys)
            missed.formUnion(published.subtracting(ours))
            for id in Swift.Set(ours) {
                _ = try await queue.record(message: .init(id), number: 1, outcome: .answered(status: 200))
            }
        }
        var violations: [Violation] = []
        if !twice.isEmpty {
            violations.append(.init(law: "two leases at once never take the same message", expected: "none twice", actual: "\(twice.count) leased twice"))
        }
        if !missed.isEmpty {
            violations.append(.init(law: "two leases at once take every due message between them", expected: "none missed", actual: "\(missed.count) missed"))
        }
        return violations
    }
}
