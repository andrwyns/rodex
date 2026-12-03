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
- The client simulates its own character, so the server sees a client-owned dash late and replicated velocity can read zero while position still changes. Time server hit windows from the position the server observes, with a cap, rather than from the push duration. Retest the cap under simulated latency.

## Workflow

1. Identify which side owns the state.
2. Decide whether the client only requests an action or needs a result.
3. Define the exact payload shape.
4. Validate type/shape, finite numeric values, permission, instance ownership, distance, game state and application-specific rate on the server. Engine throughput limits are not safe application rate limits.
5. Return only the minimum data needed.
6. If the issue is visual or responsive, keep presentation on the client and confirm server state separately.

## Output

- Describe the trust boundary.
- Show the payload shape and validation rules.
- Call out what must stay server-side.
- Give a small example of how the remote should be used.
