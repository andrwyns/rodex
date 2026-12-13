# Roblox Performance

## Topic scope

Use this topic to measure frame time, memory, load time, network and server cost, and to accept or reject a performance change. Do not use it for runtime errors without measurements, general code review, or feature architecture. Optimization patterns (streaming, replication, pooling, physics, rendering, Luau, adaptive quality) live in [performance engineering](../../../rodex-engineering/references/performance.md); this page decides whether they worked.

Evidence labels: `(Docs)` stated by Creator Docs; `(Field note)` observed in a real project, not reproduced; `(Unverified)` a starting value to tune. Budgets below are project-set, not Roblox guarantees.

## Frame budgets

| Frame time | Frame rate |
| --- | --- |
| 33.33 ms | 30 FPS |
| 16.67 ms | 60 FPS |
| 8.33 ms | 120 FPS |
| 4.17 ms | 240 FPS |

- Consistency matters as much as the average: one long frame among fast ones reads as a stutter (Docs). Judge spikes and percentiles, not mean FPS alone.
- The default client frame rate cap is 60 FPS; Windows users can raise it to 240 (Docs). A capped fast machine hides headroom, so profile the slowest target.
- Server heartbeat is capped at 60 FPS for all games (Docs). Read it in the Developer Console under Server Jobs, Heartbeat, Steps Per Sec.

## Budget sheet and acceptance

Write the budget before the change and record the device, build, scene and route with every result.

| Metric | How to measure | Starting budget (Unverified) | Pass rule |
| --- | --- | --- | --- |
| Client frame time | MicroProfiler or Shift+F5 summary on the baseline phone, same 3-minute route | 30 FPS target on low-end phones, 60 on console and desktop | 95% of frames within budget; no frame above 3× budget more than once per minute |
| Client memory | Developer Console Memory, client view, after 3 respawns | Set from the baseline device's crash-free ceiling | No category grows across repeats; total stays below the recorded ceiling |
| Server heartbeat | Server Jobs Steps Per Sec, full server, busiest round | 55 or higher | Holds through the round end and player churn |
| Server memory | Developer Console Memory, server view | Below 50% of the server's total (Docs) | Flat after 30 minutes of joins and leaves |
| Network | Shift+F3 data ping against network ping; remote counts | Data ping within 50 ms of network ping | No queueing growth during combat |
| Load time | Stopwatch from Play to control, 3 runs | Project target per device | Median within budget; no regression after an update |

Total server memory is `6.25 GiB + 100 MiB × the largest number of connected players`, and it does not shrink when players leave (Docs). Investigate client crash rates above 2–3% in the Performance Dashboard (Docs).

## Baseline and device matrix

- Establish at least one low-end Android phone or tablet as the baseline; the docs call the mobile client the best place to profile (Docs). Add a console/controller target and a desktop target for input, resolution and graphics coverage.
- Track frame time, memory, load time, server heartbeat, network/remote rate and sustained thermal behavior.
- Use the Device Simulator (a Studio beta) for aspect ratio, touch, controller, portrait/landscape and streaming behavior. It isn't accurate for memory usage, because Studio runs the server and client together (Docs); confirm memory and thermals on real devices.
- When judging frame rate on a device, set Graphics Mode to manual at maximum quality to remove the effect of the frame rate manager (Docs).

## Read the tools

**MicroProfiler** (Ctrl+F6 on desktop and Studio). On mobile, turn it on in Settings and open the shown IP address and port from a browser on the same network; the web view shows 30 recent frames by default (Docs).

- Bar colors: orange means a worker job (scripts, physics, animation) outlasted the render thread; blue means rendering took longest; red means rendering took longest and GPU Wait Time is greater than 2.5 milliseconds (Docs). Optimize by frame time first; color only suggests where.
- Threads: Main runs input, Humanoids, animation, sound and script resumes; Workers help with networking, physics and pathfinding; Render prepares, performs and presents (Docs).
- Label your own code with `debug.profilebegin(name)` and `debug.profileend()` (Docs).
- Server capture: Developer Console, MicroProfiler, Server tab, at most 60 frames after a delay of up to 4 s (Docs).

| Scope (Docs) | Points to |
| --- | --- |
| `RunService.PreRender`, `RunService.PreSimulation`, `RunService.Heartbeat` | Script work on frame events |
| `physicsStepped`, `worldStep` | Physics simulation |
| `stepHumanoid`, `stepAnimation` | Humanoids and animation |
| `updateInvalidatedFastClusters` over 4 ms | Avatar instantiation or modification |
| `Perform/Scene/computeLightingPerform`, `ShadowMapSystem` | Lights and shadows |
| `Perform/Scene/UpdateView` | Render preparation and particle updates |
| `ProcessPackets` | Incoming events and property changes |
| `Allocate Bandwidth and Run Senders` | Outgoing replication on the server |

**Developer Console** (F9). Switch between Client and Server views.

- Memory: `PlaceMemory` and `PlaceScriptMemory` show what the game controls (Docs). Leak signals are `LuaHeap` high or growing, a steadily rising `InstanceCount`, and per-script growth in `PlaceScriptMemory` (Docs). Asset load shows in `GraphicsTexture`, `GraphicsMeshParts` and `Sounds`; collision memory in `PhysicsParts` (Docs).
- Luau heap: take snapshots before and after a repeated action and compare them. The Unparented Instances view lists instances only scripts still reach (Docs); an `ObjectPool`'s idle items are expected there.
- Script Profiler: records client or server CPU time per function at 1 KHz by default or 10 KHz for short calls; it does not record threads that are waiting (Docs). Native functions show `<native>` (Docs).
- The Network tool lists web calls such as HttpService and DataStore requests, not replication (Docs).

**Overlays.** Shift+F2 shows render stats including draw calls, Shift+F5 the summary, and Shift+F3 network stats; in a Studio playtest the network overlay opens with Shift+Ctrl+F3 (Shift+⌘+F3 on Mac) (Docs). Data ping includes time in the replication queues, so data ping well above network ping means the game generates replication data faster than the network or client can take it (Docs). In the network overlay, Shift+1 cycles to the streaming panel (Docs).

**Load time.** No built-in tool measures the whole join; use a stopwatch, and enable Print Join Size Breakdown in Studio's Network settings to list the largest instances (Docs).

## Diagnose before optimizing

1. Name the symptom: frame rate, memory, load time, server heartbeat or network.
2. Reproduce one named scene and action on the same device or test profile.
3. Capture the matching tool above on the side that suffers, client or server.
4. Classify the cost: script, physics, animation, rendering/GPU, networking or spikes.
5. Hand the bottleneck to engineering with the capture; change one thing at a time.
6. Rerun the same route and compare the same metrics against the budget sheet.

## Leak check

1. Record client and server memory and a Luau heap snapshot at the start.
2. Repeat the suspect cycle at least ten times: respawn, round restart, equip and unequip, or a second client joining and leaving.
3. Take a second snapshot and compare `LuaHeap`, `InstanceCount` and the Unparented Instances view.
4. Growth that tracks the repeat count is a leak until explained. Check connections, tables keyed by players and unreleased pooled items.

## Streaming test

Test with `StreamingTargetRadius` set to its minimum value of `64`, walk the full traversal, teleport between distant areas and revisit them (Docs). Watch Output for `attempt to index nil` errors, which usually mean a missing wait (Docs). Use the [streaming rules](../../../rodex-engineering/references/performance.md#instance-streaming) for fixes.

## Traded costs

- Server ownership moves physics work to the server, aggressive preloading raises memory, and a cosmetic improvement can add network traffic. Confirm the gameplay, visuals and interaction still match before accepting a resource gain. (Unverified)
- Measure heavy combat effects with reduced-flash and reduced-shake settings both on and off, and at each `QualityGovernor` tier. (Unverified)
- Studio stats are skewed by the Studio application; read frame rate on the client (Docs).

## Verification

- Test the same scenario on the low-end Android baseline, console/controller target, desktop target, phone portrait/landscape, and a streaming-enabled profile.
- Compare against the budget sheet before and after each change, with the same route and device.
- Confirm visual tweens and effects remain client-side, gameplay state remains server-authoritative, and streamed-out instances fail safely.
- Report Lune or Studio-only results as structural evidence, never as device performance.

## Output

- Name the bottleneck and the capture that shows it.
- Give the smallest fix that likely moves the metric, owned by engineering.
- State which metric should improve, the budget it must meet and how to rerun the check.

Sources: [Identify performance issues](https://create.roblox.com/docs/performance-optimization/identify), [Design for performance](https://create.roblox.com/docs/performance-optimization/design), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler), [Memory usage](https://create.roblox.com/docs/studio/optimization/memory-usage), [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler), [Developer Console](https://create.roblox.com/docs/studio/developer-console), [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware), [Streaming techniques](https://create.roblox.com/docs/workspace/streaming/techniques).
