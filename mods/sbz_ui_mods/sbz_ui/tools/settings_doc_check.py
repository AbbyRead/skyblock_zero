#!/usr/bin/env python3
"""Compare the sbz_ui_* settings the code reads with docs/SETTINGS.md.

Usage: settings_doc_check.py MOD_DIR
Exit status 1 when a key is read but not documented, or documented but never read.
Compares keys only, not defaults.
"""
import re
import sys
from pathlib import Path

mod = Path(sys.argv[1])
READ = re.compile(r'core\.settings:get\w*\(\s*"(sbz_ui_\w+)"')
DOC_ROW = re.compile(r"^\|\s*`(sbz_ui_\w+)`", re.M)

read = {}
for path in sorted((mod / "src").rglob("*.lua")):
    text = re.sub(r"--.*", "", path.read_text())
    for key in READ.findall(text):
        read.setdefault(key, set()).add(str(path.relative_to(mod / "src")))
documented = set(DOC_ROW.findall((mod / "docs" / "SETTINGS.md").read_text()))

for key in sorted(set(read) - documented):
    print(f"read, not documented: {key} ({', '.join(sorted(read[key]))})")
for key in sorted(documented - set(read)):
    print(f"documented, never read: {key}")
print(f"{len(read)} keys read, {len(documented)} documented")
sys.exit(1 if set(read) ^ documented else 0)
