"""Split a VFXSpec export of a VFX pack into per-effect template files and a catalog.

Usage:
    python3 -I scripts/vfx_template_catalog.py PACK_JSON OUT_DIR [--slots] [--asset-map PATH]
    python3 -I scripts/vfx_template_catalog.py --self-test

PACK_JSON is the JSON that VFXSpec.capture(pack) produced. Each Model child of
the pack is a group and each of its children with an emitter, beam or trail is
one template. Other children are loose templates, flipbook parts (every emitter
named "ParticleEmitter") or decal texture swatches.
Without --slots, templates keep the pack's asset ids and OUT_DIR/assets.json maps
slot -> id. With --slots, every asset id becomes "asset:<slot>" and
OUT_DIR/slots.json lists the slot names only, so the output can be published
without third-party asset ids; --asset-map writes the slot -> id map elsewhere.
"""

import json
import re
import sys
from pathlib import Path

EFFECTS = {"ParticleEmitter", "Beam", "Trail"}
PARTS = {"Part", "MeshPart"}
CONTENT = {"Texture", "MeshId", "TextureID", "TextureId", "SoundId"}


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "x"


def walk(node):
    yield node
    for child in node.get("children", []):
        yield from walk(child)


def emitters(node):
    return [n for n in walk(node) if n["class"] == "ParticleEmitter"]


def classify_loose(node):
    nodes = list(walk(node))
    if any(n["class"] == "Decal" for n in nodes):
        return "swatches"
    ems = emitters(node)
    if not ems:
        return None
    if all(e["name"] == "ParticleEmitter" for e in ems):
        return "flipbooks"
    return "loose"


def units(pack):
    used = set()
    out = []

    def add(group, index, node, base):
        name = base
        n = 2
        while (group, name) in used:
            name = f"{base}-{n}"
            n += 1
        used.add((group, name))
        out.append({"group": group, "index": index, "slug": name, "node": node})

    for index, child in enumerate(pack.get("children", []), start=1):
        if child["class"] == "Model":
            group = slug(child["name"])
            for sub_index, unit in enumerate(child.get("children", []), start=1):
                if not any(n["class"] in EFFECTS for n in walk(unit)):
                    continue
                base = unit["name"]
                if base == "Part":
                    names = list(dict.fromkeys(e["name"] for e in emitters(unit)))
                    base = "-".join(names[:2]) or base
                add(group, [index, sub_index], reroot(unit, [index, sub_index]), slug(base))
        else:
            kind = classify_loose(child)
            if kind == "swatches":
                add(kind, [index], child, slug(child["name"]))
            elif kind == "loose":
                add(kind, [index], reroot(child, [index]), slug(emitters(child)[0]["name"]))
            elif kind == "flipbooks":
                add(kind, [index], child, "flipbook")
    return out


def assign_slots(all_units):
    slots = {}
    for unit in all_units:
        if unit["group"] == "swatches":
            for n in walk(unit["node"]):
                tex = n.get("props", {}).get("Texture")
                if n["class"] == "Decal" and tex and tex not in slots:
                    slots[tex] = "swatch/" + unit["slug"]
    for unit in all_units:
        for n in walk(unit["node"]):
            for key, value in n.get("props", {}).items():
                if key in CONTENT and isinstance(value, str) and value and value not in slots:
                    slots[value] = f"{unit['group']}/{unit['slug']}/{slug(n['name'])}"
    taken = {}
    for asset, slot in list(slots.items()):
        if slot in taken:
            k = 2
            while f"{slot}-{k}" in taken:
                k += 1
            slot = f"{slot}-{k}"
        taken[slot] = asset
        slots[asset] = slot
    return slots


def cf_mul(a, b):
    ax, ay, az, *ar = a
    bx, by, bz, *br = b
    rot = [sum(ar[i * 3 + k] * br[k * 3 + j] for k in range(3)) for i in range(3) for j in range(3)]
    pos = [sum(ar[i * 3 + k] * (bx, by, bz)[k] for k in range(3)) + (ax, ay, az)[i] for i in range(3)]
    return pos + rot


def cf_inv(a):
    x, y, z, *r = a
    rt = [r[j * 3 + i] for i in range(3) for j in range(3)]
    pos = [-sum(rt[i * 3 + k] * (x, y, z)[k] for k in range(3)) for i in range(3)]
    return pos + rt


def reroot(node, path):
    """Make a pack subtree standalone: CFrames relative to its own origin, refs relative to its root."""
    clone = json.loads(json.dumps(node))
    origin = clone.get("props", {}).get("CFrame", {}).get("cf") if clone["class"] in PARTS else None
    if origin is None:
        first = next((n["props"]["CFrame"]["cf"] for n in walk(clone) if n["class"] in PARTS and "CFrame" in n.get("props", {})), None)
        origin = (first[:3] + [1, 0, 0, 0, 1, 0, 0, 0, 1]) if first else None
    inverse = cf_inv(origin) if origin else None
    for n in walk(clone):
        props = n.get("props", {})
        for key, value in list(props.items()):
            if key == "CFrame" and n["class"] in PARTS and inverse:
                props[key] = {"cf": [round(v, 3) + 0.0 for v in cf_mul(inverse, value["cf"])]}
            elif isinstance(value, dict) and "ref" in value:
                ref = value["ref"]
                if ref[: len(path)] == path:
                    props[key] = {"ref": ref[len(path):]}
                else:
                    del props[key]
    return clone


def replace_assets(node, slots):
    clone = json.loads(json.dumps(node))
    for n in walk(clone):
        for key, value in n.get("props", {}).items():
            if key in CONTENT and isinstance(value, str) and value in slots:
                n["props"][key] = "asset:" + slots[value]
    return clone


def size_span(ns):
    vals = [k[1] for k in ns]
    return f"{min(vals):g}–{max(vals):g}" if min(vals) != max(vals) else f"{vals[0]:g}"


def nr(v):
    a, b = v["nr"]
    return f"{a:g}" if a == b else f"{a:g}–{b:g}"


def colour(cs):
    keys = cs["cs"]
    hexes = ["#%02x%02x%02x" % tuple(k[1:]) for k in keys]
    out = []
    for h in hexes:
        if not out or out[-1] != h:
            out.append(h)
    return "→".join(out)


def layer_line(e, slots):
    p = e.get("props", {})
    parts = []
    tex = p.get("Texture")
    if tex:
        parts.append("tex " + (slots.get(tex, tex) if slots else tex))
    if "FlipbookLayout" in p:
        mode = p.get("FlipbookMode", {}).get("e", "ParticleFlipbookMode.Loop").split(".")[-1]
        rate = nr(p["FlipbookFramerate"]) if "FlipbookFramerate" in p else "1"
        parts.append(f"flipbook {p['FlipbookLayout']['e'].split('.')[-1]} {mode} {rate}fps")
    parts.append("rate " + (f"{p['Rate']:g}" if "Rate" in p else "20"))
    parts.append("life " + (nr(p["Lifetime"]) if "Lifetime" in p else "5–10"))
    if "Size" in p:
        parts.append("size " + size_span(p["Size"]["ns"]))
    if "Speed" in p:
        parts.append("speed " + nr(p["Speed"]))
    if "Orientation" in p:
        parts.append(p["Orientation"]["e"].split(".")[-1])
    if "LightEmission" in p:
        parts.append(f"LE {p['LightEmission']:g}")
    if "Brightness" in p:
        parts.append(f"bright {p['Brightness']:g}")
    if "ZOffset" in p:
        parts.append(f"Z {p['ZOffset']:g}")
    if "Color" in p:
        parts.append(colour(p["Color"]))
    if p.get("LockedToPart"):
        parts.append("locked")
    if "Shape" in p:
        parts.append(p["Shape"]["e"].split(".")[-1])
    if "Enabled" in p and p["Enabled"] is False:
        parts.append("disabled")
    return f"`{e['name']}`: " + ", ".join(parts)


def summary(unit, slots):
    nodes = list(walk(unit["node"]))
    ems = [n for n in nodes if n["class"] == "ParticleEmitter"]
    beams = [n for n in nodes if n["class"] == "Beam"]
    trails = [n for n in nodes if n["class"] == "Trail"]
    extra = sorted({n["class"] for n in nodes} - {"Part", "Attachment", "ParticleEmitter", "Beam", "Trail", "Model"})
    head = f"{len(ems)} emitters"
    if beams:
        head += f", {len(beams)} beams"
    if trails:
        head += f", {len(trails)} trail"
    if extra:
        head += " (+" + ", ".join(extra) + ")"
    return head, [layer_line(e, slots) for e in ems]


def main():
    if "--self-test" in sys.argv:
        self_test()
        return
    argv = sys.argv[1:]
    asset_map = None
    if "--asset-map" in argv:
        at = argv.index("--asset-map")
        asset_map = Path(argv[at + 1])
        del argv[at : at + 2]
    args = [a for a in argv if not a.startswith("--")]
    use_slots = "--slots" in argv
    pack = json.loads(Path(args[0]).read_text(encoding="utf-8"))
    out = Path(args[1])
    all_units = units(pack)
    slots = assign_slots(all_units)
    (out / "templates").mkdir(parents=True, exist_ok=True)
    index = []
    lines = ["# VFX template catalog", "", "Generated by `scripts/vfx_template_catalog.py` from a `VFXSpec.capture` export. One row per template; layer lines list each emitter's texture, flipbook, rate, lifetime, size range, speed, orientation, light emission (LE), brightness, ZOffset and colour.", ""]
    current = None
    for unit in all_units:
        group = unit["group"]
        if group in ("swatches",):
            continue
        rel = f"templates/{group}/{unit['slug']}.json"
        if group != "flipbooks":
            node = replace_assets(unit["node"], slots) if use_slots else unit["node"]
            path = out / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(node, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
            index.append({"group": group, "slug": unit["slug"], "name": unit["node"]["name"], "file": rel, "packIndex": unit["index"]})
        if group != current:
            lines += ["", f"## {group}", ""]
            current = group
        head, layer_lines = summary(unit, slots if use_slots else None)
        title = unit["node"]["name"] if group != "flipbooks" else "flipbook " + "/".join(map(str, unit["index"]))
        link = f"[{unit['slug']}]({rel})" if group != "flipbooks" else title
        lines.append(f"### {link}")
        lines.append("")
        lines.append(f"{head}.")
        lines.append("")
        lines += [f"- {line}" for line in layer_lines]
        lines.append("")
    flip = [u for u in all_units if u["group"] == "flipbooks"]
    if flip:
        node = reroot({"class": "Model", "name": "Flipbooks", "children": [replace_assets(u["node"], slots) if use_slots else u["node"] for u in flip]}, [])
        (out / "templates/flipbooks").mkdir(parents=True, exist_ok=True)
        (out / "templates/flipbooks/flipbook-library.json").write_text(json.dumps(node, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
        index.append({"group": "flipbooks", "slug": "flipbook-library", "name": "Flipbooks", "file": "templates/flipbooks/flipbook-library.json", "packIndex": None})
    (out / "index.json").write_text(json.dumps(index, indent=1, ensure_ascii=False) + "\n", encoding="utf-8")
    (out / "catalog.md").write_text("\n".join(lines).rstrip() + "\n", encoding="utf-8")
    slot_map = dict(sorted((slot, asset) for asset, slot in slots.items()))
    if use_slots:
        (out / "slots.json").write_text(json.dumps(list(slot_map), indent=1) + "\n", encoding="utf-8")
    else:
        (out / "assets.json").write_text(json.dumps(slot_map, indent=1) + "\n", encoding="utf-8")
    if asset_map:
        asset_map.write_text(json.dumps(slot_map, indent=1) + "\n", encoding="utf-8")
    print(f"{len(index)} template files, {len(slots)} asset slots, {sum(1 for u in all_units if u['group']=='flipbooks')} flipbooks")


def self_test():
    turn = [5, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0]
    moved = cf_mul(turn, [0, 0, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1])
    assert [round(v, 6) for v in moved[:3]] == [7, 0, 0], moved
    back = cf_mul(cf_inv(turn), moved)
    assert [round(v, 6) + 0.0 for v in back] == [0, 0, 2, 1, 0, 0, 0, 1, 0, 0, 0, 1], back
    pack = {"class": "Model", "name": "Pack", "children": [
        {"class": "Model", "name": "Group", "children": [
            {"class": "Part", "name": "Fx", "props": {"CFrame": {"cf": [10, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]}}, "children": [
                {"class": "Attachment", "name": "A", "props": {"CFrame": {"cf": [0, 1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]}}},
                {"class": "Beam", "name": "B", "props": {"Attachment0": {"ref": [1, 1, 1]}, "Attachment1": {"ref": [2]}, "Texture": "rbxassetid://0"}},
            ]},
            {"class": "Part", "name": "Shelf"},
        ]},
        {"class": "Attachment", "name": "Outside"},
    ]}
    found = units(pack)
    assert [u["slug"] for u in found] == ["fx"], found
    fx = found[0]["node"]
    assert fx["props"]["CFrame"]["cf"][:3] == [0, 0, 0], fx
    assert fx["children"][0]["props"]["CFrame"]["cf"][:3] == [0, 1, 0], fx
    beam = fx["children"][1]["props"]
    assert beam["Attachment0"] == {"ref": [1]} and "Attachment1" not in beam, beam
    slots = assign_slots(found)
    assert replace_assets(fx, slots)["children"][1]["props"]["Texture"] == "asset:group/fx/b", slots
    print("self-test passed")


if __name__ == "__main__":
    main()
