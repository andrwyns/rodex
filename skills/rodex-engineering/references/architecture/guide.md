# Organize a Roblox project in Explorer

Start with the existing Explorer tree. Place each new object with the system that uses it. Create a folder when the feature has content for it. A small place may only need a map, one server Script and one screen.

## Example layout

A shop in a lobby could use the following paths. The names below illustrate ownership. Keep equivalent names and paths in an established project.

```text
ReplicatedStorage
  Shared/
    Catalog/ItemDisplay       ModuleScript shared by server and UI
    FormatPrice               ModuleScript for a shared formatting function
  Remotes/InspectItem         RemoteEvent shared by client and server
ServerScriptService
  Server/
    Main                      Script that starts the server systems
    Shop/ShopService          ModuleScript for price checks and grants
ServerStorage
  Templates/Shopkeeper        Model the server can clone into a map
StarterPlayer
  StarterPlayerScripts/
    Client/ShopController     LocalScript for input and screen updates
StarterGui
  ShopGui                     ScreenGui authored in Studio
    ShopPanel                 Frame
      Items                   ScrollingFrame
      Close                   TextButton
      ItemTemplate            TextButton with Visible set to false
Workspace
  Map/Lobby                   Model holding placed architecture and props
  Interactables/ShopCounter   Model holding the counter and its prompt
  NPCs/Shopkeeper             Active character cloned from the template
```

## Placement and naming

- Put functions used on both sides in focused ModuleScripts under `ReplicatedStorage.Shared`. Group related exports by feature once there are several. Keep a helper local to its sole caller. Clients can read replicated modules, so the server owns reward rules, private data and authoritative checks.
- Put the running server entry point and its private feature modules in `ServerScriptService`. Use `ServerStorage` for inactive server-owned assets such as maps, NPC templates and tools. A running server Script can require a ModuleScript there. Ordinary Scripts do not start there. Use `StarterPack` for tools every player receives on spawn.
- Put player-lifetime controllers in `StarterPlayerScripts`. Use `StarterCharacterScripts` for behavior that should restart with each character. A screen-local controller can live with its screen when that matches the project's lifecycle.
- Keep placed geometry, interactables and live entities in `Workspace`. Use Models for objects that move or pivot together and Folders for collections like maps or active NPCs. Preserve built-in instances such as Terrain and the current Camera. Keep unspawned templates in storage.
- Build screen layouts under `StarterGui`. Give each screen a meaningful name and group its controls under visible layout containers such as Frames or ScrollingFrames. The client operates on the player's `PlayerGui` copy. For a static sign, place a SurfaceGui directly on the counter part. For interactive buttons on that surface, author the SurfaceGui under StarterGui and set its Adornee to the queryable counter part. See [author a screen in Studio](../../../rodex-ui/references/ui/guide.md#author-a-screen-in-studio).
- Name modules and objects by purpose (`ShopService`, `ItemTemplate`, `Close`). Keep dependencies flowing from entry points into feature modules and then shared helpers. Avoid cyclic requires and catch-all utility modules. Add shared packages, test fixtures and folders only where the project uses them. Remove your own finished probes and scratch exports from the deliverable.

## Reorganizing an existing place

1. Trace the feature from its entry point to the modules, templates and world objects it uses. Identify who owns each proposed path in Studio. To use the reference scripts, create Shared and Server folders in the services above and Client under StarterPlayerScripts. Copy each source into a ModuleScript, using a Script for Main.server.luau and a LocalScript for Main.client.luau. Name both entry scripts Main and omit filename extensions from all instance names.
2. Move one related group at a time and update its consumers together. Check `require`, indexed paths, `WaitForChild`, relative `script.Parent` paths, name-based lookups and sync mappings. For a script that consumes a world object, preserve its expected class, ID or path, tags, typed attributes, initial state and pivots. Verify both the object and its handler. Leave unrelated work in place.
3. Inspect Explorer in Edit, then exercise the feature in Play from both server and client. For the shop example, confirm the server starts the service, the cloned shopkeeper appears at the counter and the client opens the authored shop exactly once. Stop Play and check the authored tree again. Report the paths changed and which checks ran.

[Roblox data model](https://create.roblox.com/docs/projects/data-model) · [Script placement](https://create.roblox.com/docs/scripting/locations) · [In-game UI containers](https://create.roblox.com/docs/ui/in-experience-containers)
