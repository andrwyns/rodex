# Exploit-resistant movement and remote abuse

Use this topic for server checks on character movement (speed, teleports, flight, noclip) and for abilities that move characters on request. QA's [audit checklist](../../rodex-qa/references/audit/guide.md#movement-and-remote-abuse) covers reviews of an existing game.

Evidence labels: `(Docs)` Creator Docs, verified 2026-12-13; `(Unverified)` design reasoning or a starting value, tune it in Studio before relying on it.

## What the client controls

- A client owns its character's physics. With that ownership it can teleport, fly, change its speed, bypass obstacles and alter collision (Docs). Every position and velocity the server reads from a player's character was authored by that client.
- Exploiters can set their Humanoid WalkSpeed to any value (Docs). Keep each player's allowed speed in server state (abilities, buffs, vehicles) and pass it to the check instead of reading it back from the character.
- An owning client can replicate Inf or NaN CFrame components and extreme velocities, which can also fling other players' characters (Docs). Treat non-finite positions as violations.
- Clients can fire every remote at any rate with any arguments, and can trigger Touched and prompt activations at any range (Docs). A movement ability request is a claim about intent, nothing more.
- Server Authority removes client-reported positions: the server simulates and clients send inputs. Creator Docs suggest it for competitive games such as shooters, racing, sports and combat (Docs). Check its status and setup in the [platform map](../../rodex-research/references/current-platform.md) and the [latency policy](production/actions-and-game-feel.md#latency-policy). The rest of this page applies to the default distributed model.

## What the server can and cannot check

| Can check from server state | Cannot check |
| --- | --- |
| Ground-plane distance over time against an allowed speed | Exact client timing: samples arrive late and in bursts |
| Rise above the last grounded point against the jump arc; hovering past it; drops faster than gravity | Humanoid state reported by the owning client (Unverified as a trust boundary) |
| Whether a straight line between accepted samples crosses static anchored geometry | Thin, moving or client-owned obstacles, and corners clipped between samples |
| Whether a requested ability is possible: cooldown, alive, server-chosen distance | Whether physics simulated by the owning client was honest (Docs) |

Creator Docs give no universal method. Their advice is to average over time because of latency, use leaky bucket accumulators for bursts, project onto the XZ plane for ground movement, and give legitimate teleports an explicit exemption system (Docs). Basic heuristics flag innocent players with unstable connections (Docs), so false positives are the primary design constraint.

## Design

[MovementValidator](../../../roblox/src/server/MovementValidator.luau) implements this design with a pure core (`observe(key, time, position, context)`) and an optional Heartbeat hookup (`start`).

1. Sample the root position on the server at a bounded cadence with a server clock. The hookup samples every 0.1 s and skips dead characters.
2. Horizontal: compare XZ distance with a distance credit. Unused allowance is banked for up to `burstSeconds` of movement, so a delayed burst passes. Debt beyond `positionSlack` becomes overflow, measured in studs.
3. Vertical: a server ray below the root decides `grounded`. Airborne rise must stay under the jump arc from the last grounded point, widened by `airSlack` on both sides for latency. Hovering past the arc and falling faster than gravity from rest also overflow. Grounded rise per sample is bounded by jump height plus walking distance.
4. Noclip (optional): `staticObstruction(geometry)` raycasts between accepted samples against anchored parts inside the given containers only. Creator Docs make the same static-geometry recommendation for hit validation, because latency makes moving obstacles unreliable (Docs).
5. Score and decide: overflow adds to a score (capped per sample, decaying per second). The decision is `ok`, `correct` (return to the last accepted position, when one sample exceeds `snapDistance` or the score exceeds `correctScore`) or `flag` (once, when the score crosses `flagScore`). A single sample cannot flag.
6. Exemptions: call `teleported` after every server move (`teleportCharacter` moves and records it), `grant` with a duration for knockback, dashes, launch pads and gliders (`vertical = true` suspends the arc check), `reset` on respawn, and pass `exempt` for game zones such as ladders and water. Seated characters are rebased unless `vehicleSpeed` is set; set it, because a client-driven vehicle is client-owned physics too.

Starting values. Tune every one from recorded legitimate play:

| Option | Start | Basis |
| --- | --- | --- |
| `walkSpeed` | 16 | The default character walk speed is 16 studs/s (Docs). Pass `maxSpeed` per sample for sprint and buffs. |
| `jumpHeight` | 7.2 | The default `CharacterJumpHeight` is 7.2 studs, but `CharacterUseJumpPower` defaults to true, so a default character jumps with `CharacterJumpPower` 50 instead (Docs). 7.2 sits above the roughly 6.4-stud apex estimated from `JumpPower` 50 (Unverified), so it is a permissive start; pass the apex measured as in the [layout guide](../../rodex-world/references/layout/guide.md#measure-the-controller-first). Raise it for games that change jumping. |
| `gravity` | 196.2 | The default `Workspace.Gravity` is 196.2 studs/s² (Docs). Pass the game's value if it changes gravity. |
| `speedTolerance`, `burstSeconds`, `positionSlack` | 0.15, 1.5, 2 | Unverified. A catch-up of more than about 1.5 s of movement overflows. |
| `verticalSlack`, `airSlack` | 3 studs, 0.5 s | Unverified. Hovering is corrected within 2 s in the specs. |
| `snapDistance` | 10 studs | Unverified. Larger single jumps are corrected at once. |
| `correctScore`, `flagScore`, `maxSampleScore`, `decayPerSecond` | 20, 120, 30, 2 | Unverified. Teleports 1 s apart flag on the fifth. |
| `correctionGrace`, `teleportGrace`, `grantPadding` | 0.5, 1, 0.5 s | Unverified. Covers the round trip before the client applies a server move. |

## False-positive sources

- Latency spikes, packet bursts and server hitches. Test with the Network Simulator, not only at a zero baseline.
- Server-applied movement without a matching `teleported` or `grant`: knockback, launch pads, spawn pads, cutscene moves, round teleports.
- Conveyors and moving platforms. The hookup adds the ground part's `AssemblyLinearVelocity`; a platform moved by tweening an anchored part may report zero (Unverified). A client can own an unanchored part it stands on and report any velocity, so `observe` caps `carrySpeed` at `maxCarrySpeed` (default 4 × `walkSpeed`, Unverified). Raise it for faster trains and conveyors. Non-finite speeds count as 0.
- Seats and vehicles, ladders and trusses, water, ragdolls, standing on another character, and characters pushing each other.
- Respawn and character replacement: the hookup resets when `player.Character` changes, and keeps the score so dying does not clear it.

## Acting on detections

- Correct first. Moving a player back to the last accepted position costs a legitimate player a rubber-band. During the grace window repeated corrections add no score.
- Flag for review. Log user ID, reason, score, position, place version and recent decisions, at most once per player per interval. The default hookup warns and never kicks.
- Kick or ban only from a reviewed pattern or a separately measured threshold, never from one detection. See the audit note on punishments a false positive can trigger.
- Withhold rewards based on accepted positions only. A pickup or checkpoint touched from a corrected position should not pay out.

## Abilities that move characters

- The client sends intent: an ability ID and a direction. The server chooses distance, speed and cooldown, flattens and normalizes the direction, and stops before static geometry.
- Reject non-numeric, NaN, infinite and zero directions before spending a cooldown. A rejected request does not start the cooldown.
- Keep the per-player ability cooldown separate from the remote rate limit in [RemoteGuard](../../../roblox/src/server/RemoteGuard.luau).
- After a server-approved move, call `teleported` or `grant` so movement validation does not report it.

## Acceptance criteria

- Legitimate routes: walking, sprinting, jump chains, stairs, ramps, ledge falls, seats, ladders, water, every teleport, knockback and launch pad, and respawn. Two clients, at a zero baseline and with added latency and jitter. Pass: 0 corrections and 0 flags. Record the route list, duration and settings.
- Simulated exploits through a test-only server hook or the Lune specs: one teleport beyond `snapDistance` is corrected on its first sample and does not flag; double speed is corrected within 3 s; hovering is corrected within 2 s; repeated teleports flag exactly once.
- Logging: at most one flag log per player per interval.
- Cost: measure the hookup's per-sample time with the server profiler at the target player count.

Sources: [Network ownership, movement validation and physics](https://create.roblox.com/docs/scripting/security/network-ownership), [Security tactics](https://create.roblox.com/docs/scripting/security/security-tactics), [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary), [Humanoid](https://create.roblox.com/docs/reference/engine/classes/Humanoid), [Workspace](https://create.roblox.com/docs/reference/engine/classes/Workspace), [Network ownership](https://create.roblox.com/docs/physics/network-ownership).
