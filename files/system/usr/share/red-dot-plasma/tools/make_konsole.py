#!/usr/bin/env python3
"""Konsole color schemes; fails on poor contrast. Usage: make_konsole.py OUT_DIR"""
import sys,pathlib
def lum(h):
    f=lambda c:(c/12.92 if c<=.03928 else ((c+.055)/1.055)**2.4); r,g,b=(f(int(h[i:i+2],16)/255) for i in(0,2,4)); return .2126*r+.7152*g+.0722*b
def cr(a,b): x,y=sorted((lum(a),lum(b)),reverse=True); return (x+.05)/(y+.05)
S={"RedDotDark":("Red Dot Dark","000000","F0F0F0",["2A2A2A","FF5C61","4CC38A","FFB300","6FA3F5","C792EA","5CC8D7","D0D0D0"],["8A8A8A","FF9094","86E0B5","FFD36B","A6C6FF","E0BDF7","9BE5EE","FFFFFF"],{0}),
"RedDotLight":("Red Dot Light","FFFFFF","141414",["141414","B5121B","146C3A","855000","1A4FB8","7A35A8","0B6470","6A6A6A"],["5A5A5A","CC1F28","1B7A45","8F5A00","2A62D0","8C48BC","12727F","3A3A3A"],set())}
o=pathlib.Path(sys.argv[1]); c=lambda h:",".join(str(int(h[i:i+2],16)) for i in(0,2,4))
for n,(d,bg,fg,a,b,skip) in S.items():
    for i,h in enumerate(a+b):
        if i not in skip: assert cr(h,bg)>=4.5,(n,i,h,cr(h,bg))
    assert len(set(a+b))==16 and cr(fg,bg)>=7
    t=f"[General]\nDescription={d}\nOpacity=1\nBlur=false\nColorRandomization=false\n"
    for k,v in [("Background",bg),("BackgroundIntense",bg),("BackgroundFaint",bg),("Foreground",fg),("ForegroundIntense","FFFFFF" if bg=="000000" else "000000"),("ForegroundFaint","A0A0A0" if bg=="000000" else "5A5A5A")]: t+=f"\n[{k}]\nColor={c(v)}\n"
    for i in range(8): t+=f"\n[Color{i}]\nColor={c(a[i])}\n\n[Color{i}Intense]\nColor={c(b[i])}\n\n[Color{i}Faint]\nColor={c(a[i])}\n"
    (o/f"{n}.colorscheme").write_text(t)
print("schemes ok, lowest contrast",round(min(cr(h,s[1]) for s in S.values() for i,h in enumerate(s[3]+s[4]) if i not in s[5]),2))
