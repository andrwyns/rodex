import json
import sys
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from validate_plugin import validate_plugin


VALID_MANIFEST = {
    "name": "roblox-dev-toolkit",
    "version": "1.2.0",
    "description": "Roblox development toolkit for Codex",
    "author": {"name": "test"},
    "skills": "./skills/",
    "interface": {"displayName": "Roblox Dev Toolkit"},
}

ROUTER = """---
name: roblox-dev-toolkit
description: Use when a Roblox request spans multiple development areas.
---
# Roblox Dev Toolkit

## Routing
- `skills/roblox-dev-toolkit`
- `skills/roblox-polish`

## Boundaries
Use this router only when no focused skill owns the request.

## Behavior
Inspect project context before advising.
"""

POLISH = """---
name: roblox-polish
description: Use when Roblox work needs VFX, audio, camera, or feedback polish.
---
# Roblox Polish

## Focus
Effects and feedback.

## Workflow
Measure, implement, verify.

## Safe Defaults
Keep outcomes server-authoritative and cosmetics client-side.

## Boundaries
Do not use for UI layout or runtime debugging.

## Output
Give placement, code, and verification.

## Verification
Test multiplayer, mobile, cleanup, and performance.
"""


class ValidatePluginTests(unittest.TestCase):
    def make_valid_root(self):
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        (root / ".codex-plugin").mkdir()
        (root / "skills" / "roblox-dev-toolkit").mkdir(parents=True)
        (root / "skills" / "roblox-polish").mkdir(parents=True)
        (root / "scripts").mkdir()
        (root / ".codex-plugin" / "plugin.json").write_text(
            json.dumps(VALID_MANIFEST), encoding="utf-8"
        )
        (root / "skills" / "roblox-dev-toolkit" / "SKILL.md").write_text(
            ROUTER, encoding="utf-8"
        )
        (root / "skills" / "roblox-polish" / "SKILL.md").write_text(
            POLISH, encoding="utf-8"
        )
        (root / "README.md").write_text("# Test plugin\n", encoding="utf-8")
        return root

    def test_valid_plugin_returns_no_errors(self):
        root = self.make_valid_root()

        self.assertEqual(validate_plugin(root), [])

    def test_router_follows_renamed_manifest(self):
        root = self.make_valid_root()
        old_router = root / "skills" / "roblox-dev-toolkit"
        old_router.rename(root / "skills" / "rodexbot")
        router = root / "skills" / "rodexbot" / "SKILL.md"
        router.write_text(ROUTER.replace("roblox-dev-toolkit", "rodexbot"), encoding="utf-8")
        manifest = dict(VALID_MANIFEST, name="rodexbot")
        (root / ".codex-plugin" / "plugin.json").write_text(json.dumps(manifest), encoding="utf-8")

        self.assertEqual(validate_plugin(root), [])

    def test_skill_identity_must_match_directory(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(POLISH.replace("name: roblox-polish", "name: unrelated"), encoding="utf-8")

        self.assertTrue(any("name must match directory" in error for error in validate_plugin(root)))

    def test_manifest_rejects_skills_outside_expected_layout(self):
        root = self.make_valid_root()
        manifest = dict(VALID_MANIFEST, skills="../../elsewhere")
        (root / ".codex-plugin" / "plugin.json").write_text(json.dumps(manifest), encoding="utf-8")

        self.assertTrue(any("skills path must resolve to" in error for error in validate_plugin(root)))

    def test_invalid_json_reports_manifest_path(self):
        root = self.make_valid_root()
        manifest = root / ".codex-plugin" / "plugin.json"
        manifest.write_text("{", encoding="utf-8")

        errors = validate_plugin(root)

        self.assertTrue(any(".codex-plugin/plugin.json" in error for error in errors))
        self.assertTrue(any("JSON" in error for error in errors))

    def test_missing_frontmatter_name_reports_skill_path(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(POLISH.replace("name: roblox-polish", "title: roblox-polish"), encoding="utf-8")

        errors = validate_plugin(root)

        self.assertTrue(any("roblox-polish/SKILL.md" in error for error in errors))
        self.assertTrue(any("name" in error for error in errors))

    def test_missing_router_target_reports_skill_name(self):
        root = self.make_valid_root()
        router = root / "skills" / "roblox-dev-toolkit" / "SKILL.md"
        router.write_text(ROUTER + "\n- `skills/missing-skill`\n", encoding="utf-8")

        errors = validate_plugin(root)

        self.assertTrue(any("missing-skill" in error for error in errors))

    def test_broken_local_markdown_link_reports_target(self):
        root = self.make_valid_root()
        readme = root / "README.md"
        readme.write_text("# Test plugin\n[missing](missing.md)\n", encoding="utf-8")

        errors = validate_plugin(root)

        self.assertTrue(any("missing.md" in error for error in errors))

    def test_fenced_markdown_examples_are_not_treated_as_links(self):
        root = self.make_valid_root()
        readme = root / "README.md"
        readme.write_text(
            "# Test plugin\n```markdown\n[example](missing.md)\n```\n",
            encoding="utf-8",
        )

        errors = validate_plugin(root)

        self.assertEqual(errors, [])

    def test_inline_markdown_examples_are_not_treated_as_links(self):
        root = self.make_valid_root()
        readme = root / "README.md"
        readme.write_text(
            "# Test plugin\nUse `[label](target)` as an example.\n",
            encoding="utf-8",
        )

        errors = validate_plugin(root)

        self.assertEqual(errors, [])

    def test_skill_description_requires_use_when_prefix(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(
            POLISH.replace(
                "description: Use when Roblox work needs VFX, audio, camera, or feedback polish.",
                "description: Roblox polish guidance.",
            ),
            encoding="utf-8",
        )

        errors = validate_plugin(root)

        self.assertTrue(any("must start with 'Use when'" in error for error in errors))

    def test_colon_before_space_in_description_needs_yaml_quotes(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        original = "Use when Roblox work needs VFX, audio, camera, or feedback polish."
        description = "Use when reviewing polish: sound and lighting."
        skill.write_text(POLISH.replace(original, description), encoding="utf-8")
        self.assertTrue(any("quote the value" in error for error in validate_plugin(root)))
        skill.write_text(POLISH.replace(original, f'"{description}"'), encoding="utf-8")
        self.assertEqual(validate_plugin(root), [])

    def test_frontmatter_rejects_indented_top_level_fields(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(
            POLISH.replace(
                "description: Use when Roblox work needs VFX, audio, camera, or feedback polish.",
                " description: Use when Roblox work needs VFX, audio, camera, or feedback polish.",
            ),
            encoding="utf-8",
        )

        errors = validate_plugin(root)

        self.assertTrue(any("top-level YAML keys" in error for error in errors))

    def test_skill_requires_boundaries_section(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(POLISH.replace("## Boundaries\nDo not use for UI layout or runtime debugging.\n\n", ""), encoding="utf-8")

        errors = validate_plugin(root)

        self.assertTrue(any("missing required section ## Boundaries" in error for error in errors))

    def test_duplicate_skill_descriptions_are_reported(self):
        root = self.make_valid_root()
        skill = root / "skills" / "roblox-polish" / "SKILL.md"
        skill.write_text(
            POLISH.replace(
                "description: Use when Roblox work needs VFX, audio, camera, or feedback polish.",
                "description: Use when a Roblox request spans multiple development areas.",
            ),
            encoding="utf-8",
        )

        errors = validate_plugin(root)

        self.assertTrue(any("duplicate skill description" in error for error in errors))


class ClaudeManifestTests(unittest.TestCase):
    make_valid_root = ValidatePluginTests.make_valid_root

    def add_claude(self, root, **overrides):
        manifest = {"name": "roblox-dev-toolkit", "version": "1.2.0"}
        manifest.update(overrides)
        (root / ".claude-plugin").mkdir(exist_ok=True)
        (root / ".claude-plugin" / "plugin.json").write_text(json.dumps(manifest), encoding="utf-8")

    def test_matching_claude_manifest_is_valid(self):
        root = self.make_valid_root()
        self.add_claude(root)
        (root / ".claude-plugin" / "marketplace.json").write_text(
            json.dumps({"name": "m", "owner": {"name": "o"}, "plugins": [{"name": "roblox-dev-toolkit", "source": "./"}]}),
            encoding="utf-8",
        )
        self.assertEqual(validate_plugin(root), [])

    def test_claude_manifest_version_must_match_codex(self):
        root = self.make_valid_root()
        self.add_claude(root, version="9.9.9")
        self.assertTrue(any("version" in error for error in validate_plugin(root)))

    def test_marketplace_source_must_be_plugin_root(self):
        root = self.make_valid_root()
        self.add_claude(root)
        (root / ".claude-plugin" / "marketplace.json").write_text(
            json.dumps({"name": "m", "owner": {"name": "o"}, "plugins": [{"name": "roblox-dev-toolkit", "source": "./elsewhere"}]}),
            encoding="utf-8",
        )
        self.assertTrue(any("source" in error for error in validate_plugin(root)))

    def test_repository_plugin_validates(self):
        self.assertEqual(validate_plugin(ROOT), [])


if __name__ == "__main__":
    unittest.main()
