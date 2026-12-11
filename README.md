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

`Delivery Store` answers `Messages` and `Queue` over any ISO 9075 database. `Delivery Dispatch` answers `Dispatch` over a queue and a sender. No target sends over a network, and no target runs a loop: a host calls `pass` on its own clock.

## Limits

- One process runs the passes. Two processes that lease at the same moment can both take a message.
- A pass sends its messages one after another under one hold of 60 seconds each. A slow destination can let a later hold end before its attempt is made, and a second pass can then send that message too.
- A pass stops at the first attempt it cannot keep. The other messages it holds wait until their hold ends.
- A destination's name is checked, not what it resolves to. The sender must check the address it connects to.
- There are no schedules and no signing keys yet.

```bash
swift test
```
