---
name: roblox-performance
description: Diagnose and improve Roblox performance. Use when the user needs profiling, load-time, memory, frame rate, or script performance help.
---

# Roblox Performance

Use this skill for performance triage and optimization.

## Focus

- Frame rate, memory, and load time.
- Script Profiler, Developer Console, MicroProfiler, and baseline device testing.
- Prioritize measured bottlenecks over speculation.
- Keep fixes targeted and verifiable.
- Design for performance early instead of only reacting after launch.
- Watch for expensive work in frame events, large table operations, duplicate assets, and heavy avatar changes.

## Workflow

1. Decide whether the problem is frame rate, memory, or load time.
2. Reproduce on a baseline device or representative Studio test.
3. Use the Developer Console for logs, memory, and network checks.
4. Use Script Profiler for CPU-heavy Lua code paths.
5. Use MicroProfiler for frame timing and engine-level bottlenecks.
6. Check whether the expensive work is happening every frame or on a high-frequency event.
7. Reduce or spread out the expensive work, then retest the same scenario.
8. Compare before and after using the same device and test path.

## Output

- Name the bottleneck.
- Then give the smallest fix that likely moves the metric.
- Say which metric should improve and how to verify it.
