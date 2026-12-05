# Roblox Performance

## Topic scope

Do not use for runtime errors without measurements, general code review, or feature architecture.

Use this topic for performance triage and optimization.

## Focus

- Frame rate, memory, and load time.
- Script Profiler, Developer Console, MicroProfiler, and baseline device testing.
- Prioritize measured bottlenecks over speculation.
- Keep fixes targeted and verifiable.
- Design for performance early instead of only reacting after launch.
- Watch for expensive work in frame events, large table operations, duplicate assets, and heavy avatar changes.

## Baseline and device matrix

- Establish at least one low-end Android phone or tablet as the performance baseline. Add a console/controller target and a desktop target for input, resolution, and graphics coverage. Treat exact limits as project- and device-specific, not universal guarantees.
- Track frame time, FPS, memory, load time, server heartbeat, network/remote rate, and sustained thermal behavior. Roblox documents 16.67 ms as one 60 FPS frame and 33.33 ms as one 30 FPS frame; use these as reference budgets, then set a realistic target for the baseline device.
- Use Device Emulator for aspect ratio, touch, controller, portrait/landscape, and streaming behavior. Do not treat Studio emulation as accurate hardware memory or thermal testing; confirm important results on real devices.

## Diagnose before optimizing

1. Reproduce one named scene and action on the same device or test profile.
2. Use the Developer Console to record memory, networking, errors, and script statistics.
3. Use Script Profiler on the client and server to find expensive Luau functions and property access.
4. Capture a MicroProfiler trace around the stutter. Classify the cost as script, physics, animation, rendering/GPU, networking, or frame-time spikes.
5. Add `debug.profilebegin()` and `debug.profileend()` around complicated code paths when the built-in labels are not specific enough.
6. Change one bottleneck at a time, rerun the same scenario, and compare the same metrics.

## Cross-device optimization patterns

- Prefer event-driven updates. Use `RunService` frame events only when per-frame work is essential; spread expensive work across frames with bounded batches.
- Tween purely visual movement on the client. Server-side `TweenService` property changes replicate every frame, which can create jitter under latency and unnecessary network traffic.
- Enable and configure Instance Streaming for large worlds; reduce unnecessary persistent models and make scripts tolerate streamed-out instances.
- Reuse meshes, textures, UI images, sounds, animation data, and effects. Avoid duplicate asset IDs, oversized textures, loading the entire Workspace, unbounded particle bursts, and repeated cloning without cleanup or pooling.
- Keep remote payloads small and event-driven. Do not replicate cosmetic effects or unchanged state every frame when clients can create presentation locally from a confirmed result.
- Treat avatar animation cost as part of the frame and memory budget. Remove unnecessary animation metadata from frequently cloned rigs and avoid creating duplicate animation tracks in hot paths.
- For UI, measure large lists, image density, layout churn, and transparency effects on the baseline device; preserve readable touch targets and controller focus while reducing unnecessary redraw work.

## Scaling patterns and traded costs

Labels: (Docs) Creator Docs, verified 2026-12-05; (Field note) seen in a real project; (Unverified) starting value to tune in Studio.

- One `Heartbeat` connection per plant, pickup or NPC does not scale. Use one scheduler that updates objects in time buckets at 2–10 Hz, or derive state from timestamps and touch models only at stage changes. (Field note)
- Stagger AI decisions with a random phase offset per NPC ([starting values](../../../rodex-engineering/references/npc/guide.md#navigation-limits-and-starting-values)). Measure the population you plan to ship.
- Physical assemblies stream in as complete units with their constraints and attachments. A moving assembly with many instances streams in all at once and can cause network and CPU spikes; keep moving assemblies lean. (Docs)
- `Highlight` count and particle quality levels limit what effects can show; see the [VFX performance budget](../../../rodex-art/references/production/vfx-recipes.md#performance-budget).
- Offer reduced-flash and reduced-shake settings for heavy combat effects, and measure the effect budget with them both on and off. (Unverified)
- Watch for traded costs: server ownership moves physics work to the server, aggressive preloading raises memory, and a cosmetic improvement can add network traffic. Confirm the gameplay, visuals and interaction still match before accepting a resource gain. (Unverified)

Sources: [Streaming](https://create.roblox.com/docs/workspace/streaming), [Highlight](https://create.roblox.com/docs/reference/engine/classes/Highlight), `memory_workspace/wiki/roblox/91-shared-references/reference/performance-optimization.md`.

## Workflow

1. Decide whether the problem is frame rate, memory, or load time.
2. Reproduce on a baseline device or representative Studio test.
3. Use the Developer Console for logs, memory, and network checks.
4. Use Script Profiler for CPU-heavy Lua code paths.
5. Use MicroProfiler for frame timing and engine-level bottlenecks.
6. Check whether the expensive work is happening every frame or on a high-frequency event.
7. Reduce or spread out the expensive work, then retest the same scenario.
8. Compare before and after using the same device and test path.

## Docs to Check

- [Performance optimization](https://create.roblox.com/docs/performance-optimization) for the identify → improve → monitor cycle.
- [Design for performance](https://create.roblox.com/docs/performance-optimization/design) for low-end baselines and device-aware design.
- [Improve performance](https://create.roblox.com/docs/performance-optimization/improve) for scripts, networking, memory, rendering, streaming, and server-side TweenService guidance.
- [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler) for frame-time traces and custom script labels.
- [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler) for client/server Luau CPU cost.
- [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes) for Device Emulator, touch, controller, and scripted test coverage.
- [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware) for physical-device frame time, memory, thermal, and network validation.
- [Instance streaming](https://create.roblox.com/docs/workspace/streaming) for dynamic world loading and memory reduction.
- [Memory usage](https://create.roblox.com/docs/studio/optimization/memory-usage) for Developer Console memory categories and Luau heap snapshots.

## Verification

- Test the same scenario on the low-end Android baseline, console/controller target, desktop target, phone portrait/landscape, and a streaming-enabled profile.
- Compare frame-time consistency, memory, load time, server heartbeat, network rate, and thermal behavior before and after each change.
- Confirm visual tweens and effects remain client-side, gameplay state remains server-authoritative, and streamed-out instances fail safely.

## Output

- Name the bottleneck.
- Then give the smallest fix that likely moves the metric.
- Say which metric should improve and how to verify it.
