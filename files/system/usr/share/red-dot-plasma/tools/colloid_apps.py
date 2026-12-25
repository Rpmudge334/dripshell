#!/usr/bin/env python3
"""App icons from Colloid on top of the round theme, which keeps folders, tray and status icons.
Usage: colloid_apps.py COLLOID_CHECKOUT ROUND_THEME OUTPUT"""
import sys,os,re,glob,shutil,pathlib
B,T,O=map(pathlib.Path,sys.argv[1:4]); H=pathlib.Path.home(); D=O/"scalable/apps"
src={p.stem:p for p in (B/"src/apps/scalable").glob("*.svg") if not p.is_symlink()}
link={p.stem:os.path.basename(os.readlink(p))[:-4] for d in("src","links") for p in (B/d/"apps/scalable").glob("*.svg") if p.is_symlink()}
def real(n,k=0): return n if n in src else real(link[n],k+1) if n in link and k<9 else None
used=set()   # icons of installed apps
for d in (H/".local/share/applications","/usr/share/applications","/var/lib/flatpak/exports/share/applications","/var/lib/snapd/desktop/applications"):
    for f in glob.glob(f"{d}/*.desktop"): used|=set(re.findall(r"^Icon=(.*)",open(f,errors="ignore").read(),re.M))
taken={f.stem for f in T.glob("*/*/*.svg") if f.parent!=T/"scalable/apps" and "@" not in f.parts[-3] and f.parts[-3]!="breeze"}
shutil.rmtree(O,ignore_errors=True); D.mkdir(parents=True); n=0
names=[x for x in set(src)|set(link) if real(x) and (x in used or x not in taken)]
for x in {real(x) for x in names}: shutil.copy(src[x],D/f"{x}.svg")
for x in names:
    if not (D/f"{x}.svg").exists(): (D/f"{x}.svg").symlink_to(real(x)+".svg")
# Not in Colloid: drawn to match
P=lambda a,b,s:f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="g" x2="0" y2="1"><stop stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs><rect x="4" y="4" width="56" height="56" rx="13" fill="url(#g)"/><g fill="none" stroke="#fff" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round">{s}</g></svg>\n'
(D/"haruna.svg").write_text(P("#E05A4E","#B5332B",'<path d="M25 20.5L44 32L25 43.5z" fill="#fff"/>'))
(D/"kubuntu-web-link.svg").write_text(P("#35B0D6","#1A7FA6",'<circle cx="32" cy="32" r="15"/><ellipse cx="32" cy="32" rx="6.5" ry="15"/><path d="M17 32H47"/>'))
(D/"kubuntu-manage-software.svg").symlink_to("plasmadiscover.svg")
shutil.copy(B/"LICENSE",O/"LICENSE")
(O/"SOURCE").write_text("App icons: github.com/vinceliuice/Colloid-icon-theme, GPL-3.0. haruna and kubuntu-web-link drawn locally.\nEverything else is inherited from RedDot-black-dark.\n")
(O/"index.theme").write_text("""[Icon Theme]
Name=Red Dot Colloid
Comment=Colloid app icons over the round Red Dot icons
Inherits=RedDot-black-dark,breeze-dark,hicolor
Example=folder
FollowsColorScheme=true
KDE-Extensions=.svg
DesktopDefault=48
DesktopSizes=16,22,32,48,64,96,128,256
ToolbarDefault=22
ToolbarSizes=16,22,32,48
MainToolbarDefault=22
MainToolbarSizes=16,22,32,48
SmallDefault=16
SmallSizes=16,22,32,48
PanelDefault=48
PanelSizes=16,22,32,48,64,96,128,256
DialogDefault=32
DialogSizes=16,22,32,48,64,128,256
Directories=scalable/apps

[scalable/apps]
Context=Applications
Size=64
MinSize=16
MaxSize=512
Type=Scalable
""")
print("names",len(names),"broken",[f.name for f in D.iterdir() if not f.exists()])
