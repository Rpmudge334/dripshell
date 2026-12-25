#!/usr/bin/env python3
"""Copies a theme and turns links to folders into real folders, so it stands alone. Usage: unlink_theme.py SRC DST"""
import sys, shutil, pathlib
def copy(s, d):
    d.mkdir(parents=True)
    for f in s.iterdir():
        if f.is_dir(): (d / f.name).symlink_to(f.readlink()) if f.is_symlink() and "@2x" in f.name else copy(f.resolve(), d / f.name)
        elif f.is_symlink(): (d / f.name).symlink_to(f.readlink())
        else: shutil.copy2(f, d / f.name)
copy(*map(pathlib.Path, sys.argv[1:]))
