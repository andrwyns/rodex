#!/usr/bin/env python3
"""Validate the local structure and contracts of a Codex plugin."""

from __future__ import annotations

import argparse
import json
import re
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Tuple


NAME_PATTERN = re.compile(r"^[A-Za-z0-9-]+$")
ROUTE_PATTERN = re.compile(r"`skills/([A-Za-z0-9-]+)`")
LINK_PATTERN = re.compile(r"\[[^\]]*\]\(([^)]+)\)")
FRONTMATTER_DELIMITER = "---"


def _relative(path: Path, root: Path) -> str:
    try:
        return path.relative_to(root).as_posix()
    except ValueError:
        return path.as_posix()


def _parse_frontmatter(path: Path, root: Path) -> Tuple[Dict[str, str], List[str]]:
    display_path = _relative(path, root)
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError as error:
        return {}, [f"{display_path}: cannot read skill ({error})"]

    if not lines or lines[0].strip() != FRONTMATTER_DELIMITER:
        return {}, [f"{display_path}: missing YAML frontmatter"]

    closing_index: Optional[int] = None
    for index in range(1, len(lines)):
        if lines[index].strip() == FRONTMATTER_DELIMITER:
            closing_index = index
            break
    if closing_index is None:
        return {}, [f"{display_path}: unterminated YAML frontmatter"]

    fields: Dict[str, str] = {}
    errors: List[str] = []
    for line in lines[1:closing_index]:
        if not line.strip():
            continue
        if line[0].isspace():
            errors.append(
                f"{display_path}: frontmatter fields must be top-level YAML keys: {line}"
            )
        if ":" not in line:
            errors.append(f"{display_path}: invalid frontmatter line: {line}")
            continue
        key, value = line.split(":", 1)
        key = key.strip()
        value = value.strip()
        if value.startswith(('"', "'")) and value.endswith(value[0]):
            value = value[1:-1]
        elif re.search(r":(?:\s|$)", value):
            errors.append(f"{display_path}: quote the value of {key} when it contains a YAML mapping separator")
        if not key or not value:
            errors.append(f"{display_path}: frontmatter field must have a value: {line}")
            continue
        fields[key] = value

    for required in ("name", "description"):
        if required not in fields:
            errors.append(f"{display_path}: frontmatter missing {required}")

    name = fields.get("name")
    if name and not NAME_PATTERN.fullmatch(name):
        errors.append(f"{display_path}: skill name must contain only letters, numbers, and hyphens")

    description = fields.get("description")
    if description and len(description) > 1024:
        errors.append(f"{display_path}: description exceeds 1024 characters")

    return fields, errors


def _validate_manifest(root: Path) -> List[str]:
    path = root / ".codex-plugin" / "plugin.json"
    display_path = _relative(path, root)
    if not path.exists():
        return [f"{display_path}: file is missing"]

    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        return [f"{display_path}: invalid JSON ({error})"]

    if not isinstance(data, dict):
        return [f"{display_path}: top-level value must be an object"]

    errors: List[str] = []
    for field in ("name", "version", "skills", "interface"):
        if field not in data:
            errors.append(f"{display_path}: missing required field {field}")
    if "skills" in data and not isinstance(data["skills"], str):
        errors.append(f"{display_path}: skills must be a string path")
    elif "skills" in data and (root / data["skills"]).resolve() != (root / "skills").resolve():
        errors.append(f"{display_path}: skills path must resolve to the plugin's skills directory")
    if "name" in data and (not isinstance(data["name"], str) or not NAME_PATTERN.fullmatch(data["name"])):
        errors.append(f"{display_path}: name must contain only letters, numbers, and hyphens")
    if "interface" in data and not isinstance(data["interface"], dict):
        errors.append(f"{display_path}: interface must be an object")
    return errors


def _validate_claude_manifests(root: Path) -> List[str]:
    """Claude Code support is optional; when present it must agree with the Codex manifest."""
    plugin_path = root / ".claude-plugin" / "plugin.json"
    if not plugin_path.exists():
        return []
    errors: List[str] = []
    try:
        plugin = json.loads(plugin_path.read_text(encoding="utf-8"))
        codex = json.loads((root / ".codex-plugin" / "plugin.json").read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        return [f"{_relative(plugin_path, root)}: invalid JSON ({error})"]
    if not isinstance(plugin, dict) or not isinstance(plugin.get("name"), str) or not NAME_PATTERN.fullmatch(plugin["name"]):
        return [f"{_relative(plugin_path, root)}: name is required and must contain only letters, numbers, and hyphens"]
    if isinstance(codex, dict):
        for field in ("name", "version"):
            if field in plugin and codex.get(field) != plugin.get(field):
                errors.append(f"{_relative(plugin_path, root)}: {field} {plugin.get(field)!r} differs from .codex-plugin ({codex.get(field)!r})")
    if "skills" in plugin:
        errors.append(f"{_relative(plugin_path, root)}: omit skills; Claude Code scans ./skills by default and the key adds a second scan")
    marketplace_path = root / ".claude-plugin" / "marketplace.json"
    if marketplace_path.exists():
        try:
            marketplace = json.loads(marketplace_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as error:
            return errors + [f"{_relative(marketplace_path, root)}: invalid JSON ({error})"]
        entries = [entry for entry in marketplace.get("plugins", []) if entry.get("name") == plugin["name"]]
        if len(entries) != 1:
            errors.append(f"{_relative(marketplace_path, root)}: must list plugin {plugin['name']!r} exactly once")
        elif (root / entries[0].get("source", "")).resolve() != root.resolve():
            errors.append(f"{_relative(marketplace_path, root)}: source for {plugin['name']!r} must point at the plugin root")
    return errors


def _validate_headings(path: Path, root: Path, required: Iterable[str]) -> List[str]:
    display_path = _relative(path, root)
    try:
        contents = path.read_text(encoding="utf-8")
    except OSError as error:
        return [f"{display_path}: cannot read skill ({error})"]
    return [
        f"{display_path}: missing required section {heading}"
        for heading in required
        if heading not in contents.splitlines()
    ]


def _validate_routes(root: Path, router_path: Path) -> List[str]:
    try:
        contents = router_path.read_text(encoding="utf-8")
    except OSError as error:
        return [f"{_relative(router_path, root)}: cannot read router ({error})"]

    known_skills = {
        skill_path.parent.name
        for skill_path in (root / "skills").glob("*/SKILL.md")
    }
    errors: List[str] = []
    for target in sorted(set(ROUTE_PATTERN.findall(contents))):
        if target not in known_skills:
            errors.append(
                f"{_relative(router_path, root)}: route target skills/{target} does not exist"
            )
    router_name = router_path.parent.name
    missing = sorted(known_skills - set(ROUTE_PATTERN.findall(contents)) - {router_name})
    for target in missing:
        errors.append(
            f"{_relative(router_path, root)}: skill skills/{target} is not referenced by router"
        )
    return errors


def _validate_skill_metadata(
    root: Path, skill_paths: Sequence[Path], parsed_fields: Dict[Path, Dict[str, str]]
) -> List[str]:
    errors: List[str] = []
    descriptions: Dict[str, Path] = {}
    for skill_path in skill_paths:
        display_path = _relative(skill_path, root)
        fields = parsed_fields.get(skill_path, {})
        if fields.get("name") and fields["name"] != skill_path.parent.name:
            errors.append(f"{display_path}: skill name must match directory {skill_path.parent.name}")
        description = fields.get("description", "")
        if description and not description.startswith("Use when"):
            errors.append(f"{display_path}: description must start with 'Use when'")
        if description:
            previous = descriptions.get(description)
            if previous is not None:
                errors.append(
                    f"{display_path}: duplicate skill description also used by {_relative(previous, root)}"
                )
            else:
                descriptions[description] = skill_path
        errors.extend(_validate_headings(skill_path, root, ("## Boundaries",)))
    return errors


def _iter_markdown_files(root: Path) -> Iterable[Path]:
    yield from sorted(
        path
        for path in root.rglob("*.md")
        if path.is_file() and not any(part.startswith(".") for part in path.relative_to(root).parts[:-1])
    )


def _without_fenced_code(contents: str) -> str:
    visible_lines: List[str] = []
    in_fence = False
    fence_marker: Optional[str] = None
    for line in contents.splitlines():
        stripped = line.lstrip()
        marker = "```" if stripped.startswith("```") else "~~~" if stripped.startswith("~~~") else None
        if marker:
            if not in_fence:
                in_fence = True
                fence_marker = marker
            elif marker == fence_marker:
                in_fence = False
                fence_marker = None
            continue
        if not in_fence:
            visible_lines.append(line)
    visible = "\n".join(visible_lines)
    return re.sub(r"`[^`\n]*`", "", visible)


def _validate_links(root: Path) -> List[str]:
    errors: List[str] = []
    for markdown_path in _iter_markdown_files(root):
        try:
            contents = markdown_path.read_text(encoding="utf-8")
        except OSError as error:
            errors.append(f"{_relative(markdown_path, root)}: cannot read Markdown ({error})")
            continue

        for raw_target in LINK_PATTERN.findall(_without_fenced_code(contents)):
            target = raw_target.strip()
            if target.startswith("<") and ">" in target:
                target = target[1 : target.index(">")]
            target = target.split(None, 1)[0] if target else target
            if not target or target.startswith(("#", "/", "http://", "https://", "mailto:")):
                continue

            target_path = target.split("#", 1)[0].split("?", 1)[0]
            if not target_path:
                continue
            resolved = (markdown_path.parent / target_path).resolve()
            try:
                resolved.relative_to(root.resolve())
            except ValueError:
                errors.append(
                    f"{_relative(markdown_path, root)}: link escapes plugin root: {target}"
                )
                continue
            if not resolved.exists():
                errors.append(
                    f"{_relative(markdown_path, root)}: local link target does not exist: {target}"
                )
    return errors


def validate_plugin(root: Path) -> List[str]:
    """Return file-specific validation errors for a plugin root."""

    root = root.resolve()
    errors = _validate_manifest(root)
    errors.extend(_validate_claude_manifests(root))
    skill_paths = sorted((root / "skills").glob("*/SKILL.md"))
    if not skill_paths:
        errors.append("skills/: no skill directories containing SKILL.md were found")

    parsed_fields: Dict[Path, Dict[str, str]] = {}
    for skill_path in skill_paths:
        _fields, skill_errors = _parse_frontmatter(skill_path, root)
        parsed_fields[skill_path] = _fields
        errors.extend(skill_errors)

    errors.extend(_validate_skill_metadata(root, skill_paths, parsed_fields))

    try:
        manifest = json.loads((root / ".codex-plugin" / "plugin.json").read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        manifest = {}
    router_name = manifest.get("name") if isinstance(manifest, dict) else None
    if isinstance(router_name, str) and NAME_PATTERN.fullmatch(router_name):
        router_path = root / "skills" / router_name / "SKILL.md"
        if not router_path.exists():
            errors.append(f"skills/{router_name}/SKILL.md: router skill is missing")
        else:
            errors.extend(_validate_headings(router_path, root, ("## Routing", "## Behavior")))
            errors.extend(_validate_routes(root, router_path))

    errors.extend(_validate_links(root))
    return sorted(set(errors))


def main(argv: Optional[Sequence[str]] = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", default=".", help="plugin root to validate")
    args = parser.parse_args(argv)

    errors = validate_plugin(Path(args.root))
    if errors:
        for error in errors:
            print(f"ERROR: {error}")
        return 1

    print("OK: plugin validation passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
