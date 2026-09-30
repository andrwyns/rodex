# Community techniques: when they fit

Checked 2026-09-29. See the [18-topic DevForum review](../../../docs/research/devforum-review.md)
for publication/edit dates, sources, tradeoffs and confidence. These are
engineering choices to evaluate, not mandatory dependencies or benchmark promises.

| Technique | Use when | Required check |
| --- | --- | --- |
| Plain modules/components or ECS such as Jecs | Repeated entities/combinations and query needs justify structure | Preserve working framework; benchmark actual physics/render/replication workload, not synthetic entity counts |
| Session wrappers such as ProfileStore | Player-owned profile lifecycle fits the project | Pin vendor API, handle nil acquisition/session loss, bound cancellation, test migrations and isolated stores |
| Typed remote dispatcher | Several named operations need a clear schema | Allowlist handlers, reject unknown operations, validate shape/context/finite values, rate-limit each action |
| Unreliable snapshots | New state replaces old state and loss/reordering is tolerable | Verify current encoded payload limits; retain reliable critical transitions/resynchronization |
| Server Authority shared simulation | Inspected engine/project support and simulation requirements justify migration | Replay-safe logic, required settings/input topology, latency/misprediction tests and measured server cost |
| Streaming-aware refactor | Large-world memory and measured loading justify it | Handle nil/late/removed objects, model lifetime, distant gameplay and critical-path regressions |
| Native compilation or parallel Actors | Profiler identifies compute hotspots | Correct types/thread-safety, supported target, startup/memory overhead and comparable before/after runs |

## Persistence wrapper cautions

Read current vendor documentation, not a forum sample alone. ProfileStore
StartSessionAsync may return nil after competing session attempts. A custom
Cancel callback disables its default timeout; give it an explicit deadline.
Routine `Steal=true` bypasses session locks and is not a normal player load.
Session-ended events invalidate mutations and saving immediately. Mock/test
stores remain isolated from live data. See the pinned vendor links in topic 03.

## Changing limits and feature states

DataStore experience budgets and external Open Cloud maintenance can compete;
per-experience, per-server, per-key and ordered-store limits are different.
Check current quota tables rather than copying old baselines. Failed writes may
have unknown outcomes; idempotent intent and reconciliation protect retries.

Some announcements retain old prose after edits. Use publication plus latest
edited update and official API/source status. Roadmap plans, future transactions,
beta UI helpers and automation agent limits are not current runtime guarantees.
