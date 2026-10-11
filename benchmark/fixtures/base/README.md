# Benchmark game

A Rojo project for a small Roblox experience.

- `src/server` -> ServerScriptService.Server (server-only code)
- `src/shared` -> ReplicatedStorage.Shared (code both sides can read)
- `src/client` -> StarterPlayer.StarterPlayerScripts.Client (client code)

Build with `rojo build -o game.rbxl`.
