#!/usr/bin/env python3
"""Report sbz_ui.<name> uses that point from a lower layer to a higher one.

Usage: layer_check.py MOD_DIR [--layers]

Layers, lowest first (see docs/ARCHITECTURE.md):
  1 foundation   shared/, themes/, bootstrap/, engine/, ui/registry, ui/formspecs, ui/layout
  2 domain       recipes/, categories/, equipment/{registry,storage,inventory,items}, waypoints/model
  3 application  inventory/*
  4 pages        crafting/*, equipment/page, waypoints/page, player_settings/*, misc/*
  5 composition  bootstrap/wiring (may reference every layer)

A symbol is "defined" by a top-level `sbz_ui.x = ...` or `function sbz_ui.x`, or by the same
forms on a table alias (`local eq = sbz_ui.equipment`). A use is a violation when the user's
layer is below the layer of every file that defines the symbol. Uses are found by name, so a
hit says where to look, not that the reference runs at load time.

--layers prints the file-to-layer map and exits.
"""
import re
import sys
from pathlib import Path

LAYER_NAMES = {1: "foundation", 2: "domain", 3: "application", 4: "pages", 5: "composition"}

# First match wins. Paths are relative to src/ without the .lua suffix.
LAYER_RULES = [
    (r"bootstrap/wiring$", 5),
    (r"(shared|themes|bootstrap|engine)/", 1),
    (r"ui/(registry|formspecs|layout)$", 1),
    (r"(recipes|categories)/", 2),
    (r"equipment/(registry|storage|inventory|items)$", 2),
    (r"waypoints/model$", 2),
    (r"inventory/", 3),
    (r"(crafting|player_settings|misc)/", 4),
    (r"(equipment|waypoints)/page$", 4),
]

# Comments are dropped and string literals blanked, so names in text do not count.
TOKEN = re.compile(r"--\[\[.*?\]\]|--[^\n]*|\"(?:\\.|[^\"\\\n])*\"|'(?:\\.|[^'\\\n])*'", re.S)
DEF = re.compile(r"^\s*sbz_ui\.(\w+)(?:\.(\w+))?\s*=[^=]", re.M)
DEF_FN = re.compile(r"^\s*function\s+sbz_ui\.(\w+)(?:\.(\w+))?", re.M)
ALIAS = re.compile(r"^\s*local\s+(\w+)\s*=\s*sbz_ui\.(\w+)\s*(?:or\s*\{\})?\s*$", re.M)
USE = re.compile(r"\bsbz_ui\.(\w+)(?:\.(\w+))?")
UI_LIBRARY = re.compile(r"\b(flow|flow_extras|gui)\b[.(]|\bsbz_ui\.form\b")


def layer_of(name):
    for pattern, layer in LAYER_RULES:
        if re.match(pattern, name):
            return layer
    return None


def strip(text):
    return TOKEN.sub(lambda m: "" if m.group().startswith("--") else '""', text)


def line_of(text, offset):
    return text.count("\n", 0, offset) + 1


def main():
    mod = Path(sys.argv[1])
    src = mod / "src"
    names = sorted(str(p.relative_to(src))[:-4] for p in src.rglob("*.lua"))
    layers = {}
    for name in names:
        layers[name] = layer_of(name)
    unmapped = [n for n, layer in layers.items() if layer is None]
    if unmapped:
        print("Files without a layer rule:", ", ".join(unmapped))
        sys.exit(2)
    if "--layers" in sys.argv:
        for name in names:
            print(f"{layers[name]} {LAYER_NAMES[layers[name]]:<12} {name}")
        return

    texts = {name: strip((src / (name + ".lua")).read_text()) for name in names}

    # defs maps "name" and "name.field" to the files that assign them.
    defs = {}
    for name, text in texts.items():
        aliases = {m.group(1): m.group(2) for m in ALIAS.finditer(text)}
        for m in list(DEF.finditer(text)) + list(DEF_FN.finditer(text)):
            defs.setdefault(m.group(1), set()).add(name)
            if m.group(2):
                defs.setdefault(m.group(1) + "." + m.group(2), set()).add(name)
        for alias, target in aliases.items():
            alias_def = re.compile(r"^\s*(?:function\s+)?" + re.escape(alias) + r"\.(\w+)\s*(?:=[^=]|\()", re.M)
            for m in alias_def.finditer(text):
                defs.setdefault(target + "." + m.group(1), set()).add(name)

    violations = {}
    for name, text in texts.items():
        if layers[name] == 5:
            continue
        aliases = {m.group(1): m.group(2) for m in ALIAS.finditer(text)}
        found = []
        for m in USE.finditer(text):
            keys = [m.group(1) + "." + m.group(2)] if m.group(2) and (m.group(1) + "." + m.group(2)) in defs else []
            keys.append(m.group(1))
            found.append((keys[0], line_of(text, m.start())))
        for alias, target in aliases.items():
            for m in re.finditer(r"\b" + re.escape(alias) + r"\.(\w+)", text):
                key = target + "." + m.group(1)
                if key in defs:
                    found.append((key, line_of(text, m.start())))
        for key, line in found:
            if key not in defs or name in defs[key]:
                continue
            definer_layers = {layers[f] for f in defs[key]}
            if layers[name] < min(definer_layers):
                violations.setdefault((name, key), (set(), line))[0].update(defs[key])
                if line < violations[(name, key)][1]:
                    violations[(name, key)] = (violations[(name, key)][0], line)

    print("Upward references (user layer below every defining layer):")
    for (name, key), (definers, line) in sorted(violations.items(), key=lambda kv: (layers[kv[0][0]], kv[0])):
        where = ", ".join(f"{f} ({LAYER_NAMES[layers[f]]})" for f in sorted(definers))
        print(f"  {name}:{line} ({LAYER_NAMES[layers[name]]}) -> sbz_ui.{key}  defined in {where}")
    print(f"{len(violations)} upward references")

    print("\nUI framework use in domain files (domain code must not load UI code):")
    hits = 0
    for name, text in texts.items():
        if layers[name] != 2:
            continue
        for m in UI_LIBRARY.finditer(text):
            print(f"  {name}:{line_of(text, m.start())}  {m.group().strip()}")
            hits += 1
    print(f"{hits} UI references in domain files")


main()
