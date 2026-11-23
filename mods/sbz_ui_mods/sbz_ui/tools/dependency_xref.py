#!/usr/bin/env python3
"""Cross-reference sbz_ui.* symbols against init.lua load order.

Usage: dependency_xref.py MOD_DIR
Load order comes from MOD_DIR/init.lua; the files are read from MOD_DIR/src/.
Reports uses of a symbol in a file that loads before every file defining it.
Does not distinguish load-time from call-time uses; read each hit.
"""
import re
import sys
from pathlib import Path

mod = Path(sys.argv[1])
init = (mod / "init.lua").read_text()
order = re.findall(r'^\s*"([\w/]+)",', init, re.M)
src = mod / "src"
rank = {name: i for i, name in enumerate(order)}

DEF = re.compile(r"^\s*sbz_ui\.(\w+)\s*=[^=]", re.M)
DEF_FN = re.compile(r"^\s*function\s+sbz_ui\.(\w+)", re.M)
USE = re.compile(r"\bsbz_ui\.(\w+)")
# Comments are dropped and string literals blanked, so names in text do not count as uses.
TOKEN = re.compile(r"--\[\[.*?\]\]|--[^\n]*|\"(?:\\.|[^\"\\\n])*\"|'(?:\\.|[^'\\\n])*'", re.S)

defs, uses = {}, {}
for name in order:
    text = (src / (name + ".lua")).read_text()
    text = TOKEN.sub(lambda m: "" if m.group().startswith("--") else '""', text)
    for m in list(DEF.finditer(text)) + list(DEF_FN.finditer(text)):
        defs.setdefault(m.group(1), set()).add(name)
    for m in USE.finditer(text):
        uses.setdefault(m.group(1), set()).add(name)

back = {}
for sym, users in sorted(uses.items()):
    if sym not in defs:
        continue
    first_def = min(rank[f] for f in defs[sym])
    for user in users:
        if rank[user] < first_def:
            definer = min(defs[sym], key=lambda f: rank[f])
            back.setdefault((user, definer), []).append(sym)

print("Back-references (user loads before definer):")
for (user, definer), syms in sorted(back.items(), key=lambda kv: (rank[kv[0][0]], rank[kv[0][1]])):
    print(f"  {user} -> {definer}: {', '.join(sorted(syms))}")
print(f"{len(back)} file pairs, {len({u for u, _ in back})} user files")

undefined = sorted(s for s in uses if s not in defs)
print("\nUsed but never assigned in a top-level sbz_ui.x form:", ", ".join(undefined) or "none")
