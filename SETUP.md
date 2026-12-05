# Rodex Setup

Rodex packages guidance skills. It does not install a Studio connection,
input bridge, or game scripts. For optional live work, follow the current
[official Studio MCP guide](https://create.roblox.com/docs/studio/mcp) and the
[capability contract](skills/rodex/references/studio-capabilities.md).
Use tools actually exposed by the harness; the new workflows also work as
planning and code guidance when Studio tools are unavailable.

## Install in Codex on Mac or Windows

Use a Codex CLI with the `codex plugin` command. To install the tagged release
from GitHub, run these commands in a terminal.

```sh
codex plugin marketplace add andrwyns/rodex --ref v3.12.0
codex plugin add rodex@rodex
codex plugin list --marketplace rodex --json
```

If you already have a checkout, you can install that copy instead. Open a
terminal in the directory containing this guide and run the following. Keep
the checkout at that path so Codex can use it for future installs.

```sh
codex plugin marketplace add .
codex plugin add rodex@rodex
codex plugin list --marketplace rodex --json
```

In the output, look for `rodex@rodex`, version `3.12.0`, with both
`installed` and `enabled` set to `true`. Open a new Codex session in your
Roblox project to use the skills.

On macOS, this command lists the Rodex roles visible to a new CLI session.
Expect eight names, including `rodex:rodex` and `rodex:rodex-qa`.

```sh
codex debug prompt-input | grep -oE 'rodex:rodex(-[a-z]+)?' | sort -u
```

## Upgrading from Rodexbot

Install `rodex@rodex` with the commands above. In a new session, verify that
the eight Rodex roles appear, then disable the old `rodexbot` plugin in your
harness. For a CLI installation from the former public marketplace, run
`codex plugin remove rodexbot@rodexbot` after verifying Rodex. Update
explicit skill references in project instructions and saved
prompts: `rodexbot` becomes `rodex`, and each specialist keeps its suffix
(for example, `rodexbot-ui` becomes `rodex-ui`).

For a personal marketplace, set the entry name to `rodex` and point its local
source path at the renamed package. Existing checkout directories may keep
their names. The [migration table](docs/skill-migration.md) also covers the
earlier Roblox Dev Toolkit skills.

## What this plugin does

- Eight broad roles with selectively loaded topic references.
- Documentation lookup with official online fallback when a local snapshot is absent.
- Server-authoritative gameplay, safe persistence, NPCs, maps, UI and polish.
- Dated official documentation, community techniques and observable UI examples.
- Separate static inspection, actual gameplay, device measurements and release evidence.

## Install in Claude Code

The repository is also a Claude Code plugin and a single-plugin marketplace
(`.claude-plugin/`). Both reuse the same `skills/` folder.

```text
/plugin install rodex --marketplace andrwyns/rodex
```

Or, in two steps: `/plugin marketplace add andrwyns/rodex`, then
`/plugin install rodex@rodex`. To try a local checkout without
installing, run `claude --plugin-dir /path/to/rodex`. Disable older copies
so the same skills are not loaded twice.

## Validate local changes

Follow the [CI commands and prerequisites](docs/VALIDATION.md#reproduce-ci-locally)
for repository checks. Use Studio Server & Clients, Device Emulator, profilers
and representative devices for runtime verification.

## What to edit first

- `skills/rodex/SKILL.md` for coordination and role routing.
- The relevant role's `SKILL.md` for topic selection and workflow.
- Its `references/` folder for detailed guidance.
- `docs/research/` for source coverage and freshness records.
- `scripts/validate_plugin.py` for structural validation.
