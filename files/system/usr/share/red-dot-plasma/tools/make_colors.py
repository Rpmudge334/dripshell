#!/usr/bin/env python3
"""Generate RedDotDark/RedDotLight KDE color schemes; fail on poor contrast."""
import sys, pathlib
def rgb(h): return tuple(int(h[i:i+2],16) for i in (0,2,4))
def lum(h):
    f=lambda c:(c/12.92 if c<=.03928 else ((c+.055)/1.055)**2.4)
    r,g,b=(f(x/255) for x in rgb(h)); return .2126*r+.7152*g+.0722*b
def cr(a,b):
    x,y=sorted((lum(a),lum(b)),reverse=True); return (x+.05)/(y+.05)
RED="D71921"
DARK=dict(Normal="FFFFFF",Inactive="A0A0A0",Active="FF7377",Link="8AB4F8",Visited="C3A6F0",Negative="FF7377",Neutral="FFB300",Positive="4CC38A")
LIGHT=dict(Normal="0A0A0A",Inactive="585858",Active="A80F18",Link="1A4FB8",Visited="6B3FA0",Negative="A80F18",Neutral="7A4300",Positive="125C32")
SEL=dict(Normal="FFFFFF",Inactive="FFF0F0",Active="FFFFFF",Link="FFF6D6",Visited="FBF2FF",Negative="FFF0F0",Neutral="FFF6D6",Positive="EFFFF3")
def scheme(name,label,bg,fg,hover,wm):
    groups={g:(b,a,fg) for g,(b,a) in bg.items()}
    groups["Selection"]=(RED,"B0141B",SEL)
    groups["Complementary"]=("000000","1A1A1A",DARK)
    out=["""[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0
"""]
    bad=[];worst=99
    c=lambda h:",".join(map(str,rgb(h)))
    for g,(b,a,f) in sorted(groups.items()):
        h="A0A0A0" if g=="Complementary" else hover
        focus="FFFFFF" if g=="Selection" else RED
        lines=[f"BackgroundAlternate={c(a)}",f"BackgroundNormal={c(b)}",f"DecorationFocus={c(focus)}",f"DecorationHover={c('FFFFFF' if g=='Selection' else h)}"]
        lines+=[f"Foreground{k}={c(v)}" for k,v in sorted(f.items())]
        for hdr in ([g,g+"][Inactive"] if g=="Header" else [g]): out.append(f"[Colors:{hdr}]\n"+"\n".join(lines)+"\n")
        for k,v in f.items():
            for surf in (b,a):
                r=cr(v,surf);worst=min(worst,r)
                if r<4.5: bad.append(f"{name} {g} {k} on {surf}: {r:.2f}")
        if g!="Selection" and cr(RED,b)<3: bad.append(f"{name} {g} focus ring {cr(RED,b):.2f}")
    out.append(f"[General]\nColorScheme={name}\nName={label}\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n")
    out.append("[WM]\n"+"\n".join(f"{k}={c(v)}" for k,v in wm.items())+"\n")
    print(f"{name}: lowest text contrast {worst:.2f}:1"); 
    return "\n".join(out),bad
S=[("RedDotDark","Red Dot Dark",dict(View=("000000","0E0E0E"),Window=("0E0E0E","1A1A1A"),Button=("1A1A1A","2A2A2A"),Header=("0E0E0E","1A1A1A"),Tooltip=("1A1A1A","2A2A2A")),DARK,"A0A0A0",
    dict(activeBackground="0E0E0E",activeBlend="FFFFFF",activeForeground="FFFFFF",inactiveBackground="0E0E0E",inactiveBlend="A0A0A0",inactiveForeground="A0A0A0")),
   ("RedDotLight","Red Dot Light",dict(View=("FFFFFF","F5F5F5"),Window=("F2F2F2","E8E8E8"),Button=("FFFFFF","E2E2E2"),Header=("F2F2F2","E8E8E8"),Tooltip=("FFFFFF","F2F2F2")),LIGHT,"707070",
    dict(activeBackground="F2F2F2",activeBlend="0A0A0A",activeForeground="0A0A0A",inactiveBackground="F2F2F2",inactiveBlend="585858",inactiveForeground="585858"))]
res=[(s[0],)+scheme(*s) for s in S]; bad=[b for r in res for b in r[2]]
if bad: print("\n".join(bad)); sys.exit(1)
d=pathlib.Path(sys.argv[1]); d.mkdir(parents=True,exist_ok=True)
for n,t,_ in res: (d/f"{n}.colors").write_text(t)
