#!/usr/bin/env python3
"""Turn the busted specs into a human readable feature list.

Scans spec/*_spec.lua for describe/context/it/pending calls and writes a
markdown outline of what the mod does, assuming every test passes.
The specs are never executed; they are tokenized, so the output is
deterministic and diffable.

Usage:
    python3 tools/spec_features.py                 # write docs/SPEC_FEATURES.md
    python3 tools/spec_features.py --out FILE      # write elsewhere ("-" = stdout)
    python3 tools/spec_features.py --check         # exit 1 if the doc is stale

Test names built at runtime (concatenation, :format) cannot be resolved
without running the suite. They print as a template, with {expr} standing in
for each computed part, and are tagged "(generated)".
"""

import argparse
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

GROUP_FUNCS = {"describe", "context", "insulate", "expose"}
TEST_FUNCS = {"it", "test", "spec", "pending"}
# Specs that test the test harness, listed apart from mod features.
INFRA_SPECS = {"mock_spec.lua"}

KEYWORDS = {
    "and", "break", "do", "else", "elseif", "end", "false", "for", "function",
    "goto", "if", "in", "local", "nil", "not", "or", "repeat", "return", "then",
    "true", "until", "while",
}
# Keywords that open a block closed by "end" (for/while open via their "do").
OPENERS = {"function", "if", "do", "repeat"}
CLOSERS = {"end", "until"}

ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b", "f": "\f",
           "v": "\v", "\\": "\\", '"': '"', "'": "'", "\n": "\n"}


class Tok:
    __slots__ = ("kind", "val", "line")

    def __init__(self, kind, val, line):
        self.kind, self.val, self.line = kind, val, line

    def __repr__(self):
        return "Tok(%s, %r)" % (self.kind, self.val)


def read_long_bracket(src, i):
    """Return (end_index, body) for a [==[ ]==] at i, or None."""
    m = re.compile(r"\[(=*)\[").match(src, i)
    if not m:
        return None
    close = "]" + m.group(1) + "]"
    end = src.find(close, m.end())
    if end < 0:
        end = len(src)
    body = src[m.end():end]
    if body.startswith("\n"):
        body = body[1:]
    return end + len(close), body


def read_quoted(src, i):
    """Return (end_index, decoded string) for a '...' or "..." at i."""
    quote = src[i]
    i += 1
    out = []
    while i < len(src) and src[i] != quote:
        c = src[i]
        if c != "\\":
            out.append(c)
            i += 1
            continue
        i += 1
        c = src[i]
        if c in ESCAPES:
            out.append(ESCAPES[c])
            i += 1
        elif c == "x":
            out.append(chr(int(src[i + 1:i + 3], 16)))
            i += 3
        elif c == "z":
            i += 1
            while i < len(src) and src[i].isspace():
                i += 1
        elif c.isdigit():
            m = re.compile(r"\d{1,3}").match(src, i)
            out.append(chr(int(m.group(0))))
            i = m.end()
        else:
            out.append(c)
            i += 1
    return i + 1, "".join(out)


def tokenize(src):
    toks = []
    i, line, n = 0, 1, len(src)
    name_re = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
    num_re = re.compile(r"0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?")
    while i < n:
        c = src[i]
        if c == "\n":
            line += 1
            i += 1
        elif c.isspace():
            i += 1
        elif src.startswith("--", i):
            lb = read_long_bracket(src, i + 2)
            if lb:
                line += src.count("\n", i, lb[0])
                i = lb[0]
            else:
                j = src.find("\n", i)
                i = n if j < 0 else j
        elif c in "\"'":
            end, val = read_quoted(src, i)
            toks.append(Tok("str", val, line))
            line += src.count("\n", i, end)
            i = end
        elif c == "[" and read_long_bracket(src, i):
            end, val = read_long_bracket(src, i)
            toks.append(Tok("str", val, line))
            line += src.count("\n", i, end)
            i = end
        elif c.isalpha() or c == "_":
            m = name_re.match(src, i)
            word = m.group(0)
            toks.append(Tok("kw" if word in KEYWORDS else "name", word, line))
            i = m.end()
        elif c.isdigit():
            m = num_re.match(src, i)
            toks.append(Tok("num", m.group(0), line))
            i = m.end()
        elif src.startswith("...", i):
            toks.append(Tok("op", "...", line))
            i += 3
        elif src.startswith("..", i):
            toks.append(Tok("op", "..", line))
            i += 2
        else:
            toks.append(Tok("op", c, line))
            i += 1
    return toks


def split_top(toks, sep):
    """Split a token list on top-level operator `sep`."""
    parts, cur, depth = [], [], 0
    for t in toks:
        if t.kind == "op" and t.val in "([{":
            depth += 1
        elif t.kind == "op" and t.val in ")]}":
            depth -= 1
        if depth == 0 and t.kind == "op" and t.val == sep:
            parts.append(cur)
            cur = []
        else:
            cur.append(t)
    parts.append(cur)
    return parts


def source_text(toks):
    """Re-join tokens into compact Lua-like source for placeholders."""
    out, prev = [], None
    for t in toks:
        text = '"%s"' % t.val if t.kind == "str" else t.val
        wordy = t.kind in ("name", "kw", "num")
        if prev is not None and prev[1] and wordy:
            out.append(" ")
        elif t.kind == "op" and t.val == ",":
            pass
        elif prev is not None and prev[0] == ",":
            out.append(" ")
        out.append(text)
        prev = (t.val if t.kind == "op" else None, wordy or t.kind == "str")
    return "".join(out)


def unwrap_parens(toks):
    while (len(toks) >= 2 and toks[0].val == "(" and toks[-1].val == ")"
           and len(split_top(toks[1:-1], "..")) >= 1
           and balanced(toks[1:-1])):
        toks = toks[1:-1]
    return toks


def balanced(toks):
    depth = 0
    for t in toks:
        if t.kind == "op" and t.val in "([{":
            depth += 1
        elif t.kind == "op" and t.val in ")]}":
            depth -= 1
            if depth < 0:
                return False
    return depth == 0


def render_format(fmt, args):
    """Substitute printf-style specs in fmt with {arg} placeholders."""
    it = iter(args)

    def sub(m):
        if m.group(0) == "%%":
            return "%"
        arg = next(it, None)
        return "{%s}" % source_text(arg) if arg else "{?}"

    return re.sub(r"%%|%[-+ #0]*\d*(?:\.\d+)?[a-zA-Z]", sub, fmt)


def render_name(toks):
    """Return (text, dynamic) for a describe/it name expression."""
    dynamic = False
    out = []
    for part in split_top(toks, ".."):
        part = unwrap_parens(part)
        if len(part) == 1 and part[0].kind == "str":
            out.append(part[0].val)
            continue
        dynamic = True
        # ("fmt"):format(a, b)
        if (part and part[0].kind == "str" and len(part) > 4
                and part[1].val == ":" and part[2].val == "format"
                and part[3].val == "("):
            args = split_top(part[4:-1], ",")
            out.append(render_format(part[0].val, args))
        elif part and part[0].val == "(" and part[1].kind == "str" \
                and len(part) > 5 and part[2].val == ")" \
                and part[3].val == ":" and part[4].val == "format":
            args = split_top(part[6:-1], ",")
            out.append(render_format(part[1].val, args))
        else:
            out.append("{%s}" % source_text(part))
    return "".join(out), dynamic


class Node:
    def __init__(self, name, dynamic, line, is_group, pending=False):
        self.name, self.dynamic, self.line = name, dynamic, line
        self.is_group, self.pending = is_group, pending
        self.children = []

    def count(self):
        if not self.is_group:
            return 1
        return sum(c.count() for c in self.children)

    def pending_count(self):
        if not self.is_group:
            return 1 if self.pending else 0
        return sum(c.pending_count() for c in self.children)


def parse_specs(toks):
    """Build a tree of groups and tests from a spec token stream."""
    root = Node("", False, 0, True)
    stack = [(root, None)]  # (node, block depth before its function body)
    depth = 0
    i, n = 0, len(toks)
    while i < n:
        t = toks[i]
        if t.kind == "kw" and t.val in OPENERS:
            depth += 1
        elif t.kind == "kw" and t.val in CLOSERS:
            depth -= 1
            while len(stack) > 1 and stack[-1][1] == depth:
                stack.pop()
        elif (t.kind == "name" and t.val in GROUP_FUNCS | TEST_FUNCS
              and i + 1 < n and toks[i + 1].val == "("
              and not (i and toks[i - 1].val in (".", ":"))
              and not (i and toks[i - 1].val == "function")):
            j, level = i + 2, 1
            while j < n and level > 0:
                if toks[j].kind == "op" and toks[j].val in "([{":
                    level += 1
                elif toks[j].kind == "op" and toks[j].val in ")]}":
                    level -= 1
                if level == 1 and toks[j].val == ",":
                    break
                if level == 0:
                    break
                j += 1
            name, dynamic = render_name(toks[i + 2:j])
            is_group = t.val in GROUP_FUNCS
            node = Node(name, dynamic, t.line, is_group, t.val == "pending")
            stack[-1][0].children.append(node)
            has_body = (j + 1 < n and toks[j].val == ","
                        and toks[j + 1].val == "function")
            if is_group and has_body:
                stack.append((node, depth))
            i = j
            continue
        i += 1
    return root


def md_escape(text):
    text = re.sub(r"([*<>])", r"\\\1", text)
    return text.replace("|", "\\|")


def to_ascii(text):
    repl = {"\u2014": "-", "\u2013": "-", "\u2019": "'", "\u2018": "'",
            "\u201c": '"', "\u201d": '"', "\u2026": "..."}
    for k, v in repl.items():
        text = text.replace(k, v)
    return text.encode("ascii", "replace").decode("ascii")


def sentence(text):
    """Capitalize the first word unless it looks like code."""
    first = text.split(" ", 1)[0] if text else ""
    if first and first.isalpha() and first.islower():
        text = text[0].upper() + text[1:]
    return text


def label(node):
    text = md_escape(to_ascii(sentence(node.name.strip())))
    if node.pending:
        text += " *(pending)*"
    elif node.dynamic:
        text += " *(generated)*"
    return text


def render_children(node, indent, lines):
    for child in node.children:
        if child.is_group:
            if child.count() == 0:
                continue
            lines.append("%s- **%s**" % ("  " * indent, label(child)))
            render_children(child, indent + 1, lines)
        else:
            lines.append("%s- %s" % ("  " * indent, label(child)))


def leading_comment(src):
    """Return the file's opening -- comment lines as one sentence."""
    lines = []
    for raw in src.splitlines():
        s = raw.strip()
        if s.startswith("--") and not s.startswith("--["):
            lines.append(s[2:].strip())
        elif not s and not lines:
            continue
        else:
            break
    return to_ascii(" ".join(lines)).strip()


def anchor(title):
    return re.sub(r"[^a-z0-9_ -]", "", title.lower()).strip().replace(" ", "-")


def build_doc(spec_dir, rel_dir):
    files = sorted(f for f in os.listdir(spec_dir) if f.endswith("_spec.lua"))
    sections = []  # (title, file, comment, node)
    for f in files:
        with open(os.path.join(spec_dir, f), encoding="utf-8") as fh:
            src = fh.read()
        root = parse_specs(tokenize(src))
        comment = leading_comment(src)
        for group in root.children:
            if group.is_group and group.count():
                sections.append((sentence(group.name.strip()), f, comment, group))
            elif not group.is_group:
                sections.append((sentence(group.name.strip()), f, comment,
                                 Node(group.name, False, group.line, True)))
                sections[-1][3].children.append(group)

    sections.sort(key=lambda s: (s[0].lower(), s[1]))
    mod = [s for s in sections if s[1] not in INFRA_SPECS]
    infra = [s for s in sections if s[1] in INFRA_SPECS]
    total = sum(s[3].count() for s in sections)
    pend = sum(s[3].pending_count() for s in sections)

    out = ["# Feature Reference (generated from specs)", ""]
    out.append("<!-- Generated by tools/spec_features.py. Do not edit by hand. -->")
    out.append("")
    out.append("This is what the mod does, as described by its busted specs. "
               "Every line is the name of a test, so the list is accurate "
               "as long as the suite passes. Regenerate it with "
               "`python3 tools/spec_features.py`.")
    out.append("")
    out.append("- %d spec files, %d tests%s" % (
        len(files), total,
        ", %d pending" % pend if pend else ", none pending"))
    out.append("- Lines tagged *(generated)* come from loops; `{expr}` marks a "
               "value filled in when the suite runs")
    out.append("")
    out.append("## Contents")
    out.append("")
    seen = {}
    for title, f, _, node in mod + infra:
        slug = anchor(title)
        seen[slug] = seen.get(slug, -1) + 1
        if seen[slug]:
            slug += "-%d" % seen[slug]
        out.append("- [%s](#%s) (%d)" % (md_escape(title), slug, node.count()))
    out.append("")

    def emit(group_list, heading_prefix=""):
        for title, f, comment, node in group_list:
            out.append("## %s" % md_escape(title))
            out.append("")
            out.append("*Source: `%s/%s`, %d tests.*" % (rel_dir, f, node.count()))
            if comment:
                out.append("")
                out.append("> %s" % md_escape(comment))
            out.append("")
            direct = [c for c in node.children if not c.is_group]
            if direct:
                for c in direct:
                    out.append("- %s" % label(c))
                out.append("")
            for sub in node.children:
                if not sub.is_group or sub.count() == 0:
                    continue
                out.append("### %s" % label(sub))
                out.append("")
                lines = []
                render_children(sub, 0, lines)
                out.extend(lines)
                out.append("")

    emit(mod)
    if infra:
        out.append("# Test infrastructure")
        out.append("")
        out.append("Specs for the test harness itself rather than the mod.")
        out.append("")
        emit(infra)
    while out and out[-1] == "":
        out.pop()
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--specs", default=os.path.join(ROOT, "spec"))
    ap.add_argument("--out", default=os.path.join(ROOT, "docs", "SPEC_FEATURES.md"),
                    help='output file, or "-" for stdout')
    ap.add_argument("--check", action="store_true",
                    help="fail if the output file differs from a fresh render")
    args = ap.parse_args()

    doc = build_doc(args.specs, os.path.relpath(args.specs, ROOT).replace(os.sep, "/"))
    if args.check:
        try:
            with open(args.out, encoding="utf-8") as fh:
                current = fh.read()
        except OSError:
            current = None
        if current != doc:
            print("%s is stale; run tools/spec_features.py" % args.out, file=sys.stderr)
            return 1
        return 0
    if args.out == "-":
        sys.stdout.write(doc)
    else:
        with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
            fh.write(doc)
        print("wrote %s" % args.out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
