# Workspace-derived state and lifecycle patterns

Use this reference when an inspected project needs persistent world entities, timed
production, item transfers, stock windows, modifiers or shared environmental
presentation. These patterns supplement the existing [architecture](architecture/guide.md),
[networking](networking/guide.md) and [data-store](datastore/guide.md) topics.
Preserve an established project implementation that already meets the contract.

The source is a 2026-08-07 Edit-mode research library for a recovered Grow a Garden
place, plus later workspace production observations. It was not a live exploit,
persistence or performance test. “Confirmed” in that library means source/hierarchy
observed in the snapshot. Recommendations below are independent designs; no
recovered game source, product ID, asset ID, roster or coefficient is prescribed.
See [scope and source manifest](../../../docs/research/workspace-findings.md).

## Select the missing contract before adding systems

For the requested flow, trace bootstrap → request → domain mutation → persistence
→ client projection → teardown. Identify loaded/session state, stable entity IDs,
owner, revision, timing basis and recovery policy. A named controller, remote or
catalog entry does not prove that a functioning server counterpart exists.

Classify copied material as reachable project code, generated output, licensed
dependency, engine default, legacy/remnant or asset. Trace callers and bindings
before retiring a duplicate. Regenerate generated transport from maintained schema
when needed; do not preserve a recovered packet implementation merely because it
is present. Import assets only after checking origin, rights and target access.

## Stable records and world projections

Keep durable entity identity independent of Tool names and world Instances.
Useful record fields are entity ID, owner ID, catalog/type ID, lifecycle state,
revision and domain-specific timing/modifier fields. Treat a world model or Tool
as a projection whose destruction does not silently decide an economic outcome.

Resolve client-proposed IDs only through authoritative indexes. Recheck ownership,
eligibility, range and state at commit. Cap batches and reject duplicate IDs or
define their explicit semantics. Placement needs a server-owned zone, finite
transform, occupancy/capacity rules and the exact inventory item being consumed.

Define replication projections separately: public appearance/owner/event state,
private inventory/currency/quest detail for its owner, and server-only grant or
probability state where appropriate. Send only the required permitted fields;
client receiver filtering does not make an already delivered profile private.
Version snapshots/deltas and define resynchronization after missed or stale state.

For movable plots/rooms, persist a local transform against a stable region ID.
Reconstruct through that region's current transform. Do not rely on several same-
named folders or a client-provided zone string as unique identity.

**Evidence example:** The source snapshot resolved harvest UUIDs through each
requester's registry, but still accepted an unbounded collection batch and used
brittle Tool-name matching elsewhere. Keep the registry idea and repair the complete
command contract; a positive ownership check is not complete validation.

## Strategy lifecycle and recoverable initialization

Share common ownership, identity, serialization, cleanup and scheduling. Put
genuinely different behavior behind small strategies: a one-time collectible and a
producer with independent outputs need different transitions, not copied entire
controllers. Define creation, active, ready, consumed, removed and recovery states
as appropriate to the game.

Separate setup from start. Load/validate a profile and allocate a region under an
explicit failure policy; initialize dependencies before subscribing or scheduling.
If setup fails midway, release provisional claims and constructed projections.
Publish readiness only after the authoritative state can serve requests. A
concurrent require-all scan cannot express those dependencies.

Maintain cleanup for index membership, connections, temporary models, tasks and
global resources. Cancellation invalidates late work by owner/generation. The
existing project's lifecycle tool is usually sufficient; do not add a framework
merely to adopt this pattern.

## Timestamp progress, named modifiers and seeded variation

Choose a timing representation that preserves the actual design:

- Timestamp-derived age suits simple uninterrupted growth.
- Accumulated effective progress or modifier intervals suit pauses and changing
  rates. Applying today's multiplier to the whole offline interval can invent
  progress that never occurred.
- Producers need stable cycle identity, bounded catch-up output and a policy for
  full capacity, missed events and expired modifiers.

On load, validate/migrate state, bound elapsed time and output, calculate only the
unprocessed interval, and commit the new progress/output together with its checkpoint
before exposing valuable results. Reconnect must not claim the same interval again.
Use test clocks to cover reversal, very large elapsed time and boundary equality.

Represent buffs as named records with source, start/end, stack policy and cap.
Derive effective stats from the active ledger; repeated multiplication without
a ledger is difficult to reverse. Define conflicts and upgrades explicitly.
UI promises such as luck or bonus strength must use the same authoritative
calculation as the reward/probability rule, with a useful breakdown.

Use independent seeded streams for variation domains. Persist the seed and
generation/catalog version. Adding a decorative roll must not change a saved
entity's value or rarity. Test deterministic reconstruction and intentional
migration; determinism is not sufficient evidence that a distribution is balanced.

## Due-work scheduling and timed public events

Maintain indexed due/eligible sets instead of one frame connection per persistent
entity or repeated full-world scans. Schedule the next semantic change: stage,
production, modifier expiry or event transition. Update visuals only as often as
their appearance needs. Measure dense-world server work, replicated writes and
client rendering before choosing cadence or a scheduler data structure.

Represent timed public events with ID, kind, start/end, seed/version and sanitized
parameters. Use one registry for start, duplicate, overlap, stop and reconnect.
Process elapsed boundaries rather than waiting for exact clock equality.

Assign one composition owner for shared presentation resources such as Lighting,
Sky, camera or global audio. Sub-effects request layers; they do not independently
overwrite the same resource. Restore prior state and disconnect inactive frame work.
Client weather or particles may illustrate an event; they never decide rewards.

## Stock and reward epochs

Choose whether stock is global, per-player or per-server before choosing storage.
An epoch plus catalog version can define a stable restock window. Store consumption
or remaining quantity separately so reconnecting does not reroll or replenish stock.
Revalidate the epoch and availability in the purchase command. Delayed scheduling
must catch up to the current window without granting every missed window blindly.

Use explicit cycle IDs for daily/session rewards and quests. Determine completion
from trusted server events and configured requirements, rather than a literal
number of completed tasks or a client completion index. Reward and claim marker
commit once. Document reset timezone, offline/session behavior and caps to players.

## Transactions across records and keys

A protected call is not a successful grant. A successful write transform is not
an active-session lock. An in-memory profile update is not necessarily durable.
Document what each adapter actually guarantees and how unknown outcomes reconcile.

Keep a same-record economic transition within the existing authoritative transaction:
consume exact item/stock, grant state, record operation ID/result and advance revision.
A retry should return the known result or reconcile the pending outcome. Retryable
persistence callbacks must remain pure with respect to outside systems.

If a large world blob requires a separate key, write a versioned blob first and
commit its revision pointer in the profile. Readers use only committed pointers.
Specify retry/recovery, orphan cleanup and conflicting session behavior. This
protects consistency through a protocol; it does not make several keys atomic.

For gifts/trades, create an expiring offer with participant IDs, item IDs, revision
and operation identity; confirm consent and invalidate readiness on offer changes.
Revalidate both inventories/capacity at acceptance. If two profiles/keys are involved,
use the project's supported durable transaction or explicit recoverable transfer
state machine. Design pending reservation, failure, reconnect and reconciliation.
Never claim an ordinary per-key UpdateAsync commits both profiles atomically.
The tested [TradeService](reference-implementations.md) implements the same-server part
of this contract.

For world-dependent paid value, preserve durable purchase intent independent of
an ephemeral Instance and define a disclosed fallback when that target expires.
Recheck current receipt API/vendor semantics, then record entitlement and receipt
identity durably before acknowledgment. Missing/cancelled ownership verification
is not punishment evidence.

## Teaching-snippet review traps

The workspace contains original clean-room snippets, historically syntax parsed.
They demonstrate shapes, not complete production services. Inspect these gaps
before adapting any sample:

| Sample shape | Guarantee still required |
| --- | --- |
| Create world record, then consume item in separate calls | Same-command atomicity or recoverable rollback/reservation |
| Copy current tables into an UpdateAsync result | Session/revision concurrency policy; stale snapshots must not overwrite newer state |
| Shallow clone nested profile tables | Snapshot isolation or controlled immutable ownership for nested records |
| Transfer(giver, recipient, item, operation) | Defined multi-profile durable protocol, capacity race handling and recovery |
| UpdateDurable callback invoking grant(profile) | Proven durability, callback retry behavior and no external/yielding side effects |
| Bitwise combination of numeric IDs as RNG seed | Stable supported-width hashing/substream contract; prevent unintended collisions |
| Action-string tutorial progression | Called only after trusted server action commits, not arbitrary client reports |
| Rate limit plus type checks | Semantic state, ownership, range, idempotency and failure results |

Treat the source's fixed rates, distances, reward counts, reset intervals and
economy coefficients as examples to choose and test for the new game.

## Verification and handoff

Use the smallest harness that tests the contract, with isolated stores/adapters
and multiple clients when cross-player visibility matters. Cover malformed and
oversized input, repeated/out-of-order requests, ownership changes, failed loads,
session loss, partial commit, disconnect/reconnect, clock edges, dense entity
counts, teardown and interrupted global effects. Record actual tests separately
from plans and source inspection.

Hand off record schema/revisions, ownership, request/result bounds, strategy
transitions, timing/modifier policy, replication projection, persistence guarantees,
recovery cases, cleanup owner and observed results. For current APIs, library
versions, quotas, paid-random-item rules and feature status, use the existing
[current-platform refresh procedure](../../rodex-research/references/current-platform.md).
