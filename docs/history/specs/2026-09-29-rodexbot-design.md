# Rodexbot 2.0 design

Rename the plugin to `rodexbot` and reduce 24 discovered skills to eight broad
roles. Keep the GitHub repository and local submodule path stable. Update the
marketplace registration name; document replacement of the old installed name.

| Role | Ownership |
| --- | --- |
| `rodexbot` | Coordination, task routing, shared brief, Studio capability checks |
| `rodexbot-research` | Current official documentation, community evidence, source freshness |
| `rodexbot-design` | Game design, growth, analytics, monetization, live operations |
| `rodexbot-engineering` | Setup, architecture, Luau, networking, persistence, NPC behavior |
| `rodexbot-world` | Maps, terrain, rooms, traversal, spatial implementation |
| `rodexbot-ui` | HUDs, menus, inventories, device input, researched UI patterns |
| `rodexbot-art` | Scene review, VFX, audio, animation, camera and lighting |
| `rodexbot-qa` | Debugging, audits, profiling, automation, gameplay testing, release readiness |

Each role is a short entry point with a selective topic index. Preserve detailed
specialist guidance and supporting resources as references without registering
them as additional skills. Every former topic has a migration destination.
Skill interface metadata describes usable roles; actual delegation depends on
the harness and user authorization. No bundled autonomous agent runtime.

Three researchers inspect official Roblox documentation, recent DevForum
techniques, and observable experience UI. Integrate dated findings, source
confidence, actionable recipes, limitations, and a freshness procedure. Treat
community techniques as proposals, not API guarantees. Popularity is dated;
observed layouts are separate from inferred implementation.

Adapt Claudeblox's shared brief, bounded ownership and evidence handoffs. Retain
its MIT notice and provenance. Exclude perpetual execution, assumed tool names,
fixed resource budgets, automatic publishing, and copied art.

Acceptance: eight discoverable skills, compact entry points, all 24 topics
preserved, current research linked from relevant roles, trustworthy persistence
and remote guidance, clean migration/setup/README, validator and routing
application checks passing, pushed to the existing GitHub repository. Static
and agent checks do not establish live Studio or device performance.
