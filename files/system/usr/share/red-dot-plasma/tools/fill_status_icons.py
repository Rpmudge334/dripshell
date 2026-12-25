#!/usr/bin/env python3
"""KDE shortens icon names (battery-080 -> battery) inside a theme before trying
its parent. Copy every Breeze Dark icon our theme would hide that way.
Usage: fill_status_icons.py THEME_DIR [BREEZE_DARK_DIR]"""
import sys,pathlib,configparser,shutil
t=pathlib.Path(sys.argv[1]); b=pathlib.Path(sys.argv[2] if len(sys.argv)>2 else "/usr/share/icons/breeze-dark")
assert not (t/"breeze").exists(), "already filled"
have={f.stem for f in t.rglob("*.svg")}
def hidden(n):
    if n in have: return False
    # KDE also maps audio-volume-high -> audio-x-generic, and so on.
    if n.split("-",1)[0]+"-x-generic" in have: return True
    while "-" in n:
        n=n.rsplit("-",1)[0]
        if n in have: return True
    return False
def load(p):
    c=configparser.ConfigParser(interpolation=None,strict=False); c.optionxform=str; c.read(p,encoding="utf-8"); return c
bi=load(b/"index.theme"); ti=load(t/"index.theme"); names=set(); n=0
for key in ("Directories","ScaledDirectories"):
    add=[]
    for d in filter(None,bi["Icon Theme"].get(key,"").split(",")):
        if not (b/d).is_dir() or d not in bi: continue
        fs=[f for f in (b/d).iterdir() if f.suffix==".svg" and f.is_file() and hidden(f.stem)]
        if not fs: continue
        o=t/"breeze"/d; o.mkdir(parents=True,exist_ok=True)
        for f in fs: shutil.copyfile(f,o/f.name); names.add(f.stem); n+=1
        add.append(f"breeze/{d}"); ti[f"breeze/{d}"]=dict(bi[d])
    if add: ti["Icon Theme"][key]=",".join(filter(None,[ti["Icon Theme"].get(key,"")]+add))
with open(t/"index.theme","w") as f: ti.write(f,space_around_delimiters=False)
print(f"{len(names)} hidden names filled, {n} files")
