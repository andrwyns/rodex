# Skill Compatibility Matrix

This matrix records intended primary ownership and safe supporting composition. A supporting skill supplies evidence or a bounded subproblem; it does not replace the primary owner.

| Primary skill | Safe supporting skills | Keep separate from primary when |
| --- | --- | --- |
| `roblox-dev-toolkit` | Any focused skill | One skill clearly owns the request |
| `roblox-workflow` | `roblox-architecture`, `roblox-engineer` | The question is concrete code structure |
| `roblox-architecture` | `roblox-engineer`, `roblox-audit` | The request is code generation or runtime diagnosis |
| `roblox-world-building` | `roblox-polish`, `roblox-art-direction` | Module structure, isolated lighting, or findings-only scene review dominates |
| `roblox-npc` | `roblox-networking`, `roblox-polish`, `roblox-docs` | A runtime symptom needs diagnosis first, or only animation/rig deformation is requested |
| `roblox-art-direction` | `roblox-world-building`, `roblox-polish` | The task is scene implementation, code review, or gameplay QA |
| `roblox-playtesting` | `roblox-automation`, `roblox-debugger` | Input automation, isolated root-cause diagnosis, or publication is the primary task |
| `roblox-engineer` | `roblox-docs`, one owning specialist | Architecture, debugging, or profiling is dominant |
| `roblox-docs` | Owning specialist | Lookup is only supporting evidence |
| `roblox-luau-assistant` | `roblox-docs`, `roblox-audit` | The request is project structure or observed failure |
| `roblox-audit` | `roblox-engineer`, `roblox-release` | The request is a new feature or isolated bug |
| `roblox-networking` | `roblox-docs`, `roblox-engineer` | Persistence or debugging is dominant |
| `roblox-datastore` | `roblox-engineer`, `roblox-release` | The request is pricing or remote design |
| `roblox-ui` | `roblox-polish`, `roblox-performance` | VFX or audio is the primary need |
| `roblox-polish` | `roblox-ui`, `roblox-performance` | Layout or runtime debugging is primary |
| `roblox-debugger` | `roblox-docs`, owning specialist | Measured profiler evidence is the primary signal |
| `roblox-performance` | `roblox-automation`, `roblox-release` | There is an error but no performance measurement |
| `roblox-automation` | `roblox-release`, `roblox-debugger` | The request is manual QA or diagnosis |
| `roblox-release` | `roblox-performance`, `roblox-datastore` | The request is implementation or live event strategy |
| `roblox-game-design` | `roblox-analytics`, `build-roblox-hit-game` | Platform-growth evaluation dominates |
| `build-roblox-hit-game` | `roblox-game-design`, `roblox-analytics` | The request is only core-loop design |
| `roblox-analytics` | `roblox-game-design`, `roblox-liveops` | Pricing or event operations dominates |
| `roblox-monetization` | `roblox-datastore`, `roblox-analytics` | KPI analysis without purchase design dominates |
| `roblox-liveops` | `roblox-analytics`, `roblox-release` | The request is initial design or ship QA |

## Consolidation policy

Keep skills separate while routing cases show distinct primary ownership. Revisit merging `roblox-analytics`, `roblox-monetization`, and `roblox-liveops`, or merging `roblox-ui` and `roblox-polish`, only after a forward-test report demonstrates persistent ambiguity.
