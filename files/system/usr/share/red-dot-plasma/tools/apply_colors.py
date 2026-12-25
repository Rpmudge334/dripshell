#!/usr/bin/env python3
"""Writes a .colors scheme into a kdeglobals file and leaves every other setting alone.
Usage: apply_colors.py SCHEME.colors KDEGLOBALS"""
import sys, re, pathlib
def read(p):
    g, cur = {"": []}, ""
    for l in p.read_text(encoding="utf-8").splitlines() if p.exists() else []:
        if re.fullmatch(r"(\[[^\]]*\])+", l.strip()): cur = l.strip(); g.setdefault(cur, [])
        elif l.strip(): g[cur].append(l)
    return g
src, dst = map(pathlib.Path, sys.argv[1:]); a, b = read(src), read(dst)
key = lambda l: l.split("=", 1)[0]
for h, lines in a.items():
    if not h: continue
    lines = [l for l in lines if key(l) not in ("Name", "shadeSortColumn")]; names = {key(l) for l in lines} | ({"ColorSchemeHash"} if h == "[General]" else set())
    b[h] = [l for l in b.get(h, []) if key(l) not in names] + lines
dst.parent.mkdir(parents=True, exist_ok=True)
dst.write_text("\n\n".join("\n".join(([h] if h else []) + l) for h, l in b.items() if h or l) + "\n", encoding="utf-8")
