# Projectiles

The server owns every shot: it validates the request, simulates the path, and applies hits and damage. Clients draw a cosmetic copy from the same parameters. [Projectile](../../../roblox/src/shared/Projectile.luau) is the shared stepped-raycast simulation and [ProjectileService](../../../roblox/src/server/ProjectileService.luau) is the server owner. Both are tested in the Lune simulation only; see [reference implementations](reference-implementations.md#studio-validation-still-required) for the Studio checks that remain.

Evidence labels: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` a proposed starting value, tune it in Studio before relying on it.

## Hitscan, simulated or physical

| Kind | Use when | Server resolution |
| --- | --- | --- |
| Hitscan | Travel time is below a frame at gameplay range: rifles, lasers, melee reach | One raycast from the validated origin. For a client-claimed hit, check attacker, target and obstruction at one past time with [PositionHistory](../../../roblox/src/shared/PositionHistory.luau), as `CombatHitbox:tryClaim` does. |
| Simulated | Players see travel, drop or pierce, or can dodge: arrows, rockets, magic bolts | `Projectile` stepped raycasts inside `ProjectileService` |
| Physical | The object should tumble, bounce or push props | Unanchored parts with server ownership; see [physics](physics.md). Kinematic shots stay more predictable ([field note](production/actions-and-game-feel.md#weapons-projectiles-and-props)). |

## Simulation contract

- Position is closed form: `origin + direction * speed * t + 0.5 * gravity * t^2`. Each step raycasts the chord between two consecutive positions, so copies stepped at different frame rates lie on the same curve and differ only by chord error under gravity, at most `|gravity| * step^2 / 8` (about 0.007 studs at 196.2 studs/s² and a 1/60 s step).
- Tunnelling: a ray only tests its own length, up to 15,000 studs (Docs). Cast the whole chord every step. A ray shorter than the distance moved, such as `velocity.Unit`, skips thin walls. `Projectile.validate` rejects a `speed * step` above the length limit.
- Step size still matters for moving targets and arcs. At 300 studs/s a 1/60 s step moves 5 studs per sample, and a target can cross the line between samples. Shorten `step` for fast shots against fast targets; it costs one raycast per step per shot.
- `maxDistance` clips the final chord, so nothing past it is hit. `lifetime` ends the shot at that age. `ended` reports `hit`, `distance`, `lifetime` or `stopped`.
- `onHit(result, projectile)` returns `"stop"`, `"pierce"` (the default, counted against `pierce`) or `"pass"` (free, for glass or allies). The projectile excludes each pierced or passed part with `RaycastParams.ExcludeInstances`; exclusions take priority over inclusions (Docs), so an include-list filter keeps working. The params object belongs to one shot.
- No parts on the server: a shot is a table and raycasts. Clients draw tracers and impacts. Pool those visuals with the `ObjectPool` module instead of creating and destroying a part per shot (Unverified).

## Fire request validation

The client sends `weaponName, origin, direction, fireTime` once per shot. `ProjectileService:listen(guard, remote)` registers it with [RemoteGuard](../../../roblox/src/server/RemoteGuard.luau), so the rate bucket, argument count, finite vectors and the name pattern are checked before `fire` runs. `fire` then checks, cheapest first:

1. Known weapon, unit direction (magnitude within 0.001 of 1), finite `fireTime`.
2. Living shooter with a HumanoidRootPart. The origin is within `originTolerance` (default 4 studs, Unverified) of the root, and a raycast from the root to the origin is clear, so a muzzle pushed through a wall is rejected.
3. Cooldown per attacker and weapon on the server clock, never on the client's `fireTime`.
4. The `takeAmmo` hook last, so a rejected shot never spends ammo.
5. `startTime = clamp(fireTime, now - maxRewind, now)` (default `maxRewind` 0.2 s, Unverified). The server fast-forwards the shot by `now - startTime` at once.

NPCs call `fire` directly with their model as the attacker and share the same rules.

A hit part resolves to the nearest ancestor Model that has a Humanoid, so armour and accessories in nested models damage their character. If `canDamage` or `onHit` throws, only that shot stops and the error goes to `onError` (default `warn`); other shots keep updating.

## Server time and client catch-up

- Stamp shots with `workspace:GetServerTimeNow()`. On a client it is an estimate of server time that never decreases and runs within 0.6% of the local clock, and it is not secure for timed rewards (Docs). Treat a client `fireTime` as a claim and clamp it.
- Replicate each accepted shot once as `shooter, weaponName, origin, direction, startTime`. Each client builds `Projectile.new` from the shared weapon config and calls `advanceTo(workspace:GetServerTimeNow() - startTime)` every frame. A late receiver fast-forwards through the skipped flight, raycasting it, so the tracer appears mid-flight and still stops at a wall it would already have hit.
- The shooter's client draws its own predicted copy at once and ignores its replicated shot.
- Client raycasts are cosmetic. A client may not have streamed in distant parts, so a raycast there can miss (Docs). Show confirmed hits (hit markers, damage numbers) from a separate server event.

```lua
local projectile = Projectile.new({
	config = Weapons[weaponName].projectile,
	origin = origin,
	direction = direction,
	onHit = showImpact,
})
local connection
connection = RunService.RenderStepped:Connect(function()
	local alive = projectile:advanceTo(workspace:GetServerTimeNow() - startTime)
	tracer.Position = projectile.position
	if not alive then
		connection:Disconnect()
		releaseTracer(tracer)
	end
end)
```

## Lag compensation

- Fast-forwarding from a clamped `fireTime` offsets the shooter's send delay, but targets are evaluated where the server sees them now. A moving target that the shooter saw elsewhere can still be missed.
- When multi-client tests show misses players notice, add rewind for hitscan weapons: evaluate the claim against PositionHistory at one view time, with attacker, target and obstruction at that same time, and a rewind cap (`CombatHitbox:tryClaim`). Do not mix an old attacker position with a current target.
- Rewind and fast-forward both hand the shooter a free advantage up to the cap. Keep `maxRewind` small and tune it from latency trials, as in the [latency policy](production/actions-and-game-feel.md#latency-policy).

## Bandwidth

- Send one fire event per shot, never per-frame positions. A 10-shot-per-second weapon costs 10 messages per second per shooter; syncing 20 live bullets every frame at 60 fps costs 1,200.
- RemoteEvent and UnreliableRemoteEvent requests share a limit of about 500 per second per client for each remote type (Docs). RemoteGuard's bucket is the application limit.
- For frequent cosmetic shots, an [UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent) is never resent, drops payloads over 1,000 bytes, and compression makes the size hard to check before firing (Docs). Keep each message to one shot; never batch an unbounded list.
- When every client must see the shot, as with a slow rocket players dodge, use a reliable RemoteEvent for ordering and delivery (Docs).

## Acceptance criteria

| Case | Expected |
| --- | --- |
| Thin wall at the highest speed and largest step | The shot stops at the wall face. |
| Target just past `maxDistance` | No hit; `ended` is `distance`. |
| Pierce N through a line of characters | N + 1 models damaged, each once; allies pass; a wall stops it. |
| Spoofed origin, origin behind a wall, non-unit or NaN direction | Rejected before cooldown or ammo; nothing replicated. |
| Cooldown spam, empty ammo | Rejected on the server clock; ammo spent only by accepted shots. |
| Old or future `fireTime` | Clamped to `[now - maxRewind, now]`. |
| Late client copy | Appears mid-flight and stops at the same wall within chord error. |
| Server parts | No BasePart created per shot. |
| Studio, two clients with Network Simulator latency and streaming on | Client impacts match server impacts on static geometry; record the misses against moving targets before tuning `maxRewind`. |

`roblox/tests/unit/Projectile.spec.luau` covers the first eight rows in the simulated DataModel, whose Raycast tests axis-aligned boxes only. The last row needs Studio.

Sources: [WorldRoot:Raycast](https://create.roblox.com/docs/reference/engine/classes/WorldRoot), [RaycastParams](https://create.roblox.com/docs/reference/engine/datatypes/RaycastParams), [Raycasting](https://create.roblox.com/docs/workspace/raycasting), [Workspace:GetServerTimeNow](https://create.roblox.com/docs/reference/engine/classes/Workspace#GetServerTimeNow).
