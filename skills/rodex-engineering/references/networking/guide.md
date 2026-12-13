# Roblox Networking

## Topic scope

Do not use for persistence schema, API lookup, or runtime bug diagnosis as the primary task.

Use this topic for remote and replication design.

## Focus

- Server authoritative state for anything meaningful.
- Validate all client input as hostile input.
- Choose `RemoteEvent` for fire-and-forget signals.
- Choose `RemoteFunction` only when the client truly needs a return value.
- Keep payloads small and explicit.
- Replication controls delivery and visibility; it does not authorize a client request. Treat every client-triggered action as a trust boundary, including prompts, click detectors, touches and client-owned physics.
- Keep authoritative lists, such as a chest's contents, on the server. Check that a submitted tool is in the player's own Backpack or character, and commit without yielding between check and write so same-frame repeats cannot duplicate items. Grant a consumable's reward before destroying the item, and destroy it only if the grant succeeded.
- The client simulates its own character, so the server sees a client-owned dash late and replicated velocity can read zero while position still changes. Time server hit windows from the position the server observes, with a cap, rather than from the push duration. Retest the cap under simulated latency. For speed, teleport and flight checks, see [movement validation](../movement-validation.md).

## Transport, ordering and timing

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

| Remote type | Delivery | Use for |
| --- | --- | --- |
| `RemoteEvent` | Reliable and ordered per direction, including across different instances of the type (Docs) | Requests, state transitions, confirmed outcomes |
| `RemoteFunction` | Reliable, but the caller yields, and responses can return out of order when callbacks yield (Docs) | Client-to-server queries that need a result |
| `UnreliableRemoteEvent` | No delivery or order guarantee; payloads over 1,000 bytes are dropped (Docs) | Replaceable cosmetic snapshots that carry a sequence number |

- Payloads: a function arrives as `nil`, a metatable is lost, and an instance the receiver cannot see, such as one in ServerStorage or one created locally, arrives as `nil` (Docs). Do not mix numeric and string keys or leave `nil` holes in arrays (Docs). Send stable IDs, not instances that may be server-only or streamed out.
- Throughput: about 500 client-to-server requests per second per client, shared by every remote of the same type (Docs). Excess reliable events are delayed and excess unreliable ones are dropped. This is an engine ceiling, not an application rate limit.
- Never await `InvokeClient`: if the client does not return, the server yields forever (Docs). Push with `FireClient` and accept a separate validated request instead.
- Replication order: a property or attribute change followed by a remote can reach the client in either order; two changes of the same type generally arrive in order (Docs). Put what the handler needs in the payload, or wait on the change signal. Handlers start in message order, but a handler that yields lets the next one start (Docs), so revalidate state after every yield.
- Shared timing: publish an absolute end time such as `workspace:GetServerTimeNow() + duration` once and let clients count down; the function returns the client's best estimate of server time (Docs). Late receivers seek a still-active effect or skip an expired one. Do not fire a remote per tick.
- Prompts: `ProximityPrompt.Triggered` did not fire beyond the server's `MaxActivationDistance` even when a client raised it locally (Field note, Studio 2026-12-02). Only `Triggered` has a server-side distance check; an exploiter can send other prompt events such as `PromptButtonHoldBegan` and `TriggerEnded` from any distance, even while `Enabled` is false on the server, and can shorten `HoldDuration` (Docs). Check distance, state and hold time in every handler that changes state.
- Private state goes to its owner with `FireClient(owner, ...)`. A profile broadcast to all clients leaked private fields in one inspected game (Field note).
- In an existing game, match its remote layout. One game read direct children of `ReplicatedStorage.Remotes` while empty `Events` and `Functions` folders went unused (Field note). Do not re-layout silently.

Sources: [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote), [Remote event throttling](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent), [Remote function reference](https://create.roblox.com/docs/reference/engine/classes/RemoteFunction), [Attribute replication order](https://create.roblox.com/docs/scripting/attributes), [Workspace:GetServerTimeNow](https://create.roblox.com/docs/reference/engine/classes/Workspace#GetServerTimeNow), [Securing client-triggered instances](https://create.roblox.com/docs/scripting/security/client-server-boundary#securing-client-triggered-instances).

## Workflow

1. Identify which side owns the state.
2. Decide whether the client only requests an action or needs a result.
3. Define the exact payload shape.
4. Validate type/shape, finite numeric values, permission, instance ownership, distance, game state and application-specific rate on the server. Engine throughput limits are not safe application rate limits. Run the cheapest rejection first: rate bucket, then argument count, types, finite bounds and sizes, then the catalog allowlist, then ownership and game state (Unverified). The [Validate](../../../../roblox/src/shared/Validate.luau) and [RemoteGuard](../../../../roblox/src/server/RemoteGuard.luau) modules cover the first layers.
5. Return only the minimum data needed.
6. If the issue is visual or responsive, keep presentation on the client and confirm server state separately.

## Output

- Describe the trust boundary.
- Show the payload shape and validation rules.
- Call out what must stay server-side.
- Give a small example of how the remote should be used.
