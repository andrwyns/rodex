# Roblox Luau Assistant

## Topic scope

Do not use for project-structure decisions, API fact verification, or observed runtime diagnosis as the primary task.

Use this topic for code work in Luau.

## Focus

- Generate small, testable ModuleScripts.
- Prefer explicit APIs and typed contracts where useful.
- Keep server logic server-side and client presentation client-side.
- Refactor one responsibility per module.

## Module and class pattern

Evidence labels: `(Measured)` measured in Roblox Studio; `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` research or a proposed starting value, tune it in Studio before relying on it.

- A ModuleScript runs once per environment, and later `require` calls return the same reference (Docs). The server and each client get separate copies, so a shared module is not shared memory. Requiring modules in a cycle raises a recursive-require error (Docs).
- Use a metatable class with a constructor. Every object that connects events owns a [Cleanup](../../../../roblox/src/shared/Cleanup.luau) and exposes `Destroy`; per-character objects clean up on `Humanoid.Died` or `Destroying` so respawns do not stack connections.

```lua
local Cleanup = require(script.Parent.Cleanup)

local Thing = {}
Thing.__index = Thing

function Thing.new()
	return setmetatable({ cleanup = Cleanup.new() }, Thing)
end

function Thing:Destroy()
	self.cleanup:destroy()
end

return Thing
```

- Services are singletons started once; objects such as NPC brains, rounds and projectiles are created and destroyed by services. [ServiceLoader](../../../../roblox/src/shared/ServiceLoader.luau) runs `Init` on every service in `Priority` order, then `Start`. Requiring every module concurrently raced for GUI, lighting and remotes in an inspected game (Field note).
- Prefer composition: inject behavior as functions or small strategy tables instead of inheritance chains.
- Inject what a test cannot control: clock, store, wait function and player list. That lets Lune specs run modules with fakes. [StateMachine](../../../../roblox/src/shared/StateMachine.luau) and [RoundService](../../../../roblox/src/server/RoundService.luau) follow this pattern.
- Types describe contracts; they do not validate remote input. A `::` cast informs the checker only.

## Pitfalls

- `string.gsub` returns two values, so `table.insert(list, name:gsub(...))` passes three arguments and errors. Wrap the call in parentheses (Field note).
- Floats round-trip through properties: `WalkSpeed = 7.2` read back as 7.199999809 (Field note). Compare with a tolerance, or capture the value after assignment.
- Passing a CFrame where a number was expected threw `Unable to cast CoordinateFrame to float` inside PreSimulation, and the symptom looked like a frozen head (Field note). Read the first error in Output before tuning motion.
- Attribute names allow letters, numbers, periods, hyphens, slashes and underscores, but no spaces (Docs). Strip spaces before using a display name as a key.
- Setting `Name` after `Instance.new(className, parent)` fires `ChildAdded` with the default name (Field note). Set properties before parenting.
- Studio's require cache can outlive a source edit; see [stale state](../../../rodex-qa/references/debugger/guide.md#studio-debugger-and-stale-state).

Sources: [Module scripts](https://create.roblox.com/docs/scripting/module), [Instance:SetAttribute](https://create.roblox.com/docs/reference/engine/classes/Instance#SetAttribute), [Type checking](https://create.roblox.com/docs/luau/type-checking), `memory_workspace/wiki/roblox/91-shared-references/reference/luau-types-modules.md`, `memory_workspace/wiki/roblox/91-shared-references/reference/weapon-systems.md`.

## Output

- Give copy-paste Luau when helpful.
- Explain code in plain language.
- Preserve existing architecture unless the user asks for a change.
