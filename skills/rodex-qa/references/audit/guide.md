# Roblox Audit

## Topic scope

Do not use for designing a new feature, fixing one isolated bug, or profiling without codebase review.

Use this topic to review an existing Roblox project.

## Focus

- Server authority for rewards, purchases, damage, inventory, and saved data.
- Third-party models, including animation packs: look for scripts nested inside unusual parents such as `Pose` or configuration objects, a known backdoor pattern, and remove them before use.
- Remote input validation, request frequency, and trust boundaries.
- Module boundaries, project structure, and dependency direction.
- Cleanup, lifecycle, and connection leaks.
- Data safety, retry behavior, and migration risk.
- Performance smells such as per-frame work, duplicate assets, and heavy replication.
- Clear, actionable findings with file and line references when code is available.

## Workflow

1. Identify the scope: whole repo, subsystem, or one bug.
2. Inspect the project structure and the scripts that own state.
3. Trace client inputs to the server code that validates or mutates state.
4. Check that server-only logic stays in `ServerScriptService` or another server-only container.
5. Look for untrusted remotes, missing validation, and rate-limit gaps.
6. Inspect save/load code for `pcall`, key stability, and migration safety.
7. Look for cleanup problems like lingering connections, spawned instances, or runaway loops.
8. Classify performance issues by whether they are constant, high-frequency, or load-time costs.
9. End with prioritized fixes that are smallest first and safest first.

## Player text, targets and imports

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen in a real project.

- Every player-written string shown outside the chat pipeline needs filtering: signs, pet names, external content and stored text shown again later. Use `TextService:FilterStringAsync(text, fromUserId)` on the server, then `GetNonChatStringForBroadcastAsync()` for text everyone sees or `GetNonChatStringForUserAsync()` for one viewer. (Docs)
- Refilter stored text each time it is retrieved for display; a name that passed last month is not a filtered result today. (Docs)
- `TextFilterResult:GetChatForUserAsync()` is deprecated and returns an empty string. Route chat through the chat service instead. (Docs)
- Fail closed: wrap both calls in `pcall`, and when either errors show nothing or a placeholder, never the raw text. The documented example displays nothing on failure. Hiding a raw name in one client UI does not secure a replicated world label. (Docs)
- Check that every target belongs to the requester. One farming game accepted a tool used on any player's plot. Avoid punishments a false positive can trigger, such as a permanent ban on one ownership mismatch. (Field note)
- `ProximityPrompt.RequiresLineOfSight` only hides the prompt when the camera's view of it is blocked. It is a client presentation check; keep server distance and obstruction checks. (Docs)
- Reject aim directions and positions that are NaN, infinite or zero-length before any cost is spent: no ammo, cooldown or charge consumed. (Field note)
- Count scripts after inserting any third-party asset, before Play. A Creator Store listing that said "No scripts" contained two. (Field note, Studio, 2026-12-03)
- For remotes, check in this order: rate, type and bounds, allowlist, then ownership and state. Cheap checks first keep floods from reaching expensive work (Unverified; see [networking](../../../rodex-engineering/references/networking/guide.md)).

Sources: [Text filtering](https://create.roblox.com/docs/ui/text-filtering), [TextFilterResult](https://create.roblox.com/docs/reference/engine/classes/TextFilterResult), [ProximityPrompt](https://create.roblox.com/docs/reference/engine/classes/ProximityPrompt), [Third-party vulnerabilities](https://create.roblox.com/docs/scripting/security/third-party-vulnerabilities).

## Movement and remote abuse

Use the engineering [movement validation guide](../../../rodex-engineering/references/movement-validation.md) for the trust model, false-positive sources and acceptance criteria. In a review, check:

- Every server decision that reads a player's character position or velocity, such as rewards, checkpoints, range checks or hit validation. These values come from the client. Find what limits the damage of a teleport or speed hack on each path.
- Remotes that move a character. A handler that moves the character to a client-supplied position, or by a client-supplied distance or speed, is a teleport or speed hack. The server should choose distance and cooldown, validate and flatten the direction, stop at static geometry and not start a cooldown on a rejected request.
- The movement check, if any. It should tolerate latency bursts, decay its score, exempt server teleports, knockback, seats and respawn explicitly, correct before it flags, and never kick on one sample.
- Punishment paths. A kick or ban reachable from one movement sample is a high-severity finding even when no exploit is shown.
- Evidence. Lune specs show the check's logic. Report legitimate-route runs with latency on two clients as a separate result, or mark them `INCOMPLETE`.

## Output

- Lead with findings by severity.
- Separate confirmed bugs from risks or assumptions.
- Recommend the smallest safe fix first.
- Include assumptions only when the codebase does not show the answer directly.
- When no bugs are found, still note residual risks or test gaps.

## Reviewing a change

Start at the changed contract and follow one existing caller through it. For a renamed loadout field, inspect the profile loader, the equip command, the character setup path and the next save. Run a fixture written in the old format through those actual entry points when available. A default added by the new loader can hide a migration that silently clears the old selection.

For each finding, name the caller and input, show the first incorrect result, and explain the player or data impact. Include a file and line for the owning branch and a check that would distinguish the fix. If two legacy items share a name, preserve both copies and identify which selection behavior needs a product decision.
