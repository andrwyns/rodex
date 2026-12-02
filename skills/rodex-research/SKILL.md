---
name: rodex-research
description: Use when a Roblox answer depends on changeable facts, including current Creator Hub docs, exact API members and signatures, limits and quotas, policy, beta or deprecation status, Studio or Open Cloud capabilities.
---

# Rodex Research

Resolve uncertain facts with evidence. Load the relevant topic, not the whole
knowledge library. Report what the source establishes and what remains unknown.

## References

| Need | Read |
| --- | --- |
| API lookup, execution context, local search | [Documentation guide](references/docs/guide.md) |
| Task-to-document navigation | [Development map](references/docs/references/development-map.md) |
| Diagnostic evidence | [Debugging playbook](references/docs/references/debugging-playbook.md) |
| Current topics, status and refresh procedure | [Platform knowledge map](references/current-platform.md) |
| Which claims are verified, when, and against which source | [Claims registry](../../docs/claims/claims.json) (`python3 scripts/check_claims.py check`) |
| Dated workspace observations and case-study provenance | [Workspace findings](../../docs/research/workspace-findings.md) and [production evidence](../../docs/production-guide.md) |

## Workflow

1. Identify the exact claim, class/member and client/server/parallel/Studio
   context. Separate implementation questions from evidence lookup.
2. If a Creator Documentation checkout is available, search it with
   `python3 references/docs/scripts/search_docs.py QUERY --root DOCS_ROOT`.
   Resolve the script relative to this installed skill. Read the matching page.
3. If the checkout is absent, continue with current official Creator Hub,
   Roblox Creator Documentation source or Luau documentation online. A missing
   local root is a fallback condition, not a reason to stop useful research.
4. For rollout questions, read the [engine release notes](https://create.roblox.com/docs/release-notes) and follow the dated staff announcement, including updates at the top of its first post. A member in the API dump can still be pending or Studio-only. Check API security, thread-safety, deprecation and availability. Record the
   URL and check date. Recheck changing limits, policies and beta claims live.
5. Use DevForum discussions to discover techniques and tradeoffs. Confirm
   engine behavior with official sources; label community advice and inference.
6. Return the smallest supported answer, source links, applicable context and
   a verification path. Update project-owned references only within task scope.

## Boundaries

Engineering owns implementation; QA owns observed failures; UI and art own
visual design. This role supplies evidence to them. A dated reference is a
navigation aid, not a guarantee that every page or live engine build was audited.
Never invent API members or assume tools are installed because a guide names them.

## Output

Claim → source and date → execution context → supported conclusion → remaining
uncertainty → targeted check. Distinguish documented behavior, inspected code,
community suggestions and observed runtime results.
