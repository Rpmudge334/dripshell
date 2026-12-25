#!/usr/bin/env python3
"""Swaps the clock in a copy of KDE's own lock or login screen. Stops if KDE's file is not what we expect.
Usage: use_gooey_clock.py lock LockScreenUi.qml | login Main.qml"""
import re, sys
kind, path = sys.argv[1:]; s = open(path, encoding="utf-8").read()
def once(pattern, new, text):
    text, n = re.subn(pattern, new, text, flags=re.M)
    if n != 1: raise SystemExit(f"{path}: this Plasma version's file is different ({pattern!r} found {n} times). Nothing was changed.")
    return text
s = once(r"^(\s+)Clock \{", r"\1GooeyClock {", s)
if kind == "login":     # the word goes to the top left and stays visible
    m = re.search(r"\n( +)Image \{\n\s+id: logo\n.*?\n\1\}\n", s, re.S)
    if not m: raise SystemExit(f"{path}: logo not found. Nothing was changed.")
    b = m[0]
    b = once(r"anchors\.horizontalCenter: parent\.horizontalCenter", "anchors.left: parent.left", b)
    b = once(r"anchors\.bottom: footer\.top", "anchors.top: parent.top", b)
    b = once(r"anchors\.bottomMargin: .*", "anchors.margins: Kirigami.Units.gridUnit * 2", b)
    b = once(r"opacity: loginScreenRoot\.uiVisible \? 0 : 1", "opacity: 0.9", b)
    b = once(r"gridUnit \* 3\.5", "gridUnit * 2.2", b)
    s = s[:m.start()] + b + s[m.end():]
    s = once(r"visible: !softwareRendering && config\.showlogo === \"shown\"", "visible: false", s)
open(path, "w", encoding="utf-8").write(s)
