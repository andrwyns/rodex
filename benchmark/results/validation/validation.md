# Benchmark check validation

Generated 2026-12-13T03:04:41+00:00 at commit `fcd3a7ba3b`. Machine scores (0-1) of stored solutions; this shows the hidden checks discriminate, not that any agent is good.

| Task | Reference | Naive | Unchanged fixture | Naive fails |
|---|---:|---:|---:|---|
| T01-datastore-session | 1.0 | 0.23 | 0.0 | C1, C3, C4, C5, C6, C7, C8, C9, C10, C11, A1, M1, M2 |
| T02-secure-coin-pickup | 1.0 | 0.4222 | 0.0 | C2, C3, C4, C5, C6, C7, C8, C9 |
| T03-remote-validation | 1.0 | 0.5632 | 0.0 | C2, C5, C6, C7, C8, C9, M2 |
| T04-mobile-shop-ui | 1.0 | 0.2662 | 0.0 | C2, C3, C4, C5, C6, C7, C8, C9, C11 |
| T05-receipt-idempotency | 1.0 | 0.5556 | 0.0 | C2, C3, C4, C5, C6, C7, C8 |
| T06-npc-lifecycle | 1.0 | 0.37 | 0.0 | C2, C3, C4, C5, C6, C7, C8, C10, C11 |
| T07-inventory-ownership | 1.0 | 0.3944 | 0.0 | C2, C3, C4, C5, C6, C7, C8, C9, M2 |
| T08-combat-authority | 1.0 | 0.5556 | 0.0 | C2, C3, C4, C5, C6, C7, C8 |
| T09-round-state-sync | 1.0 | 0.05 | 0.0 | C1, C2, C3, C4, C5, C6, C7, C9, A1, M1, M2 |
| T10-character-lifecycle | 1.0 | 0.3786 | 0.0 | C2, C3, C4, C5, C7, C9 |
| T11-proximity-performance | 1.0 | 0.8333 | 0.0 | C4, M2 |
| T12-integration-release | 1.0 | 0.375 | 0.2083 | C2, C3, C4, C5, C7, C8 |
| T13-dash-authority | 1.0 | 0.5278 | 0.0 | C3, C4, C5, C6, C7, C8, M2 |
| T14-trade-duplication | 1.0 | 0.5278 | 0.0 | C3, C4, C5, C6, C7, C8, M2 |
| T15-camera-shake | 1.0 | 0.4889 | 0.0 | C2, C4, C5, C6, C7, C8, M2 |

Problems: none

Tools: lune lune 0.10.5, selene selene 0.31.0, stylua stylua 2.5.2
