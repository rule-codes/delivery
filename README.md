# delivery

A product of rule.codes, private for now: the delivery of messages over HTTP. A client hands in a message for a destination; delivery sends it when it is due, sends it again when the destination fails, and keeps every attempt.

## What it holds

- A **message** is what is sent, where, from when, and how often at most. Its destination is an `http` or `https` address on a host that the public internet reaches; this machine and private networks are refused.
- An **attempt** is one try to deliver a message: the moment, what it met, and the moment from which the next attempt may be made, if one follows.
- A **standing** is where a message stands: waiting, delivered, failed or cancelled. It is not kept. It follows from the message and its attempts.
- A **lease** is one pass's hold on a due message. It ends by itself after 60 seconds, so a pass that died blocks nothing.

Time is an input: every implementation takes `now`. The name of a new message is an input too.

## Four contracts

| Contract | Kind | What it is |
|---|---|---|
| `Delivery.Messages` | what a client may ask | publish, read, cancel, list the failed, send a failed one again. The answerer knows the owner. |
| `Delivery.Dispatch` | what a host may ask | one pass over the messages that are due |
| `Delivery.Queue` | what the store must do | lease due messages, keep an attempt |
| `Delivery.Sender` | what an adapter must do | send one message once. Whoever composes it decides how a message is signed. |

`Delivery Store` answers `Messages` and `Queue` over any ISO 9075 database. `Delivery Dispatch` answers `Dispatch` over a queue and a sender. `Delivery HTTP Client` answers `Sender` over the public client of http-client: it resolves the destination's name, sends to no address that is not globally reachable, follows no redirect, and adds the headers its `signing` function gives for the attempt. A header of the signing replaces the message's header of the same name. A signing that gives nothing means the message is not sent, and the attempt is unreachable. A leased message names its owner, so the signing can use that owner's key. A status is the outcome; a refused address, a header that is no HTTP field and a failed exchange are all `unreachable`. `Delivery QStash` answers the QStash API of Upstash, as the package qstash declares it, over `Messages`: `QStash.API(over: messages, now:)`. A host that mounts it gives `HTTP.answer(request, with: api)` each request of one owner.

## Accounts

`Delivery.Accounts` is what the party that sells the service may ask: `open` an account for an owner, with an optional allowance of attempts a day, `renew` its token, and read its `usage` in a span of time. `open` and `renew` give the credentials once: the token to publish with and the two signing secrets. `Delivery.Admission` is what a host must find before it answers or signs: the account that holds a token, and an owner's account. `Delivery Store` answers both.

- The store keeps the SHA-256 digest of a token, never the token. The signing secrets are kept readable, because an account may ask for them.
- The store makes no secrets: the host gives `Delivery.Accounts` a function that makes one, from a source that cannot be guessed.
- One attempt is one unit of usage, a retry included. Usage is counted from the attempts the store keeps.
- A publish for an account that used its allowance in the current day (UTC) is refused as `exhausted`. An owner without an account has no allowance.
- An owner is an opaque name the seller chooses. It is not an email address or another personal detail.

## QStash over Delivery

- A publish becomes one message. The method is POST unless `Upstash-Method` says otherwise. The attempts are `Upstash-Retries` plus one, and three retries when the field is absent. `Upstash-Not-Before` is the due moment; without it, `Upstash-Delay` after now; without both, now. `Content-Type` and every `Upstash-Forward-` field are the message's headers.
- A publish that asks for a feature that is not served is answered with 400 and the field's name, and nothing is kept: a callback or a failure callback and their options, a deduplication id, content-based deduplication, a retry-delay expression, a timeout, flow control, a label, redacted fields, a schedule. Any other `Upstash-` field, such as the SDK's telemetry, is read and not used.
- More than 100 retries, a delay of more than a year, and a not-before moment after the year 9999 are answered with 400.
- A destination that is not a public http or https address is answered with 400. A URL group is such a destination.
- `get` gives a message that waits, with QStash's member names and its moments in milliseconds. A message that was delivered, failed or cancelled is 404, as QStash removes a message that is done. `cancel` gives `{"cancelled": 1}`, and 404 for a message that is done or not there.
- Who asks is not read here. The host reads the bearer token and builds `Messages` for that owner.

No target runs a loop: a host calls `pass` on its own clock.

## Limits

- One process runs the passes. Two processes that lease at the same moment can both take a message.
- A pass sends its messages one after another under one hold of 60 seconds each. A slow destination can let a later hold end before its attempt is made, and a second pass can then send that message too.
- A pass stops at the first attempt it cannot keep. The other messages it holds wait until their hold ends.
- The sender checks the addresses a name resolves to, and the transport then resolves the name again to connect. A name whose answer changes between the two is not caught.
- A header is checked only when it is sent. A message with a header that is no HTTP field is accepted and then fails every attempt.
- `QStash.Signature.headers(for:key:moment:)` gives the headers of one attempt: `Upstash-Signature`, made for that attempt over the destination as it was published and the body as it is sent, `Upstash-Message-Id` and `Upstash-Retried`. `GET /v2/keys` gives the keys the answer was built with. The keys are not kept in the store yet, and they cannot be rotated: `POST /v2/keys/rotate` is 404.
- `QStash.API.answer(over:messages:now:)` answers any request for the account that holds its bearer token, with that account's messages and signing keys. A request without a known token gets 401 with `{"error":"unauthorized"}`; the wording of QStash's own 401 was not compared. A publish over the allowance gets 429 without the `RateLimit-` fields QStash sends, so the SDK reports a rate limit without its numbers.
- `QStash.Signature.signing(over:now:)` is the sender's signing: each attempt is signed with the current key of the message's owner. A message whose owner has no account is not sent.
- There are no schedules.
- A typed field that cannot be read, such as `Upstash-Delay: 10` without a unit, makes the request no publish, and the answer is 404 where QStash gives 400.
- A publish puts an address after a fixed path, so the request's path holds `//`. In the run by hand, http-server's Hummingbird responder passed such a path on as it was sent; no kept test shows it.
- The QStash answer was run once by hand against the SDK of Upstash itself (`@upstash/qstash` 2.13.0, on 12 December 2026), behind http-server's Hummingbird responder on macOS: publish, get, cancel and the refusal of a callback worked, and the SDK's `Receiver` verified the signature of an attempt and rejected another body. That run is not a kept test. The tests here send requests written as that SDK's source prints them.

```bash
swift test
```
