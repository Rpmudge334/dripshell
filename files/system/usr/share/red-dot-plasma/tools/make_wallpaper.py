#!/usr/bin/env python3
"""Dot-grid wallpaper, dark and light. Usage: make_wallpaper.py OUT_PACKAGE_DIR"""
import sys,json,math,pathlib
from PIL import Image,ImageDraw
W,H,S,STEP=1920,1080,4,24
def make(bg,lo,hi,red,path):
    im=Image.new("RGB",(W*S,H*S),bg); d=ImageDraw.Draw(im); cx,cy=W/2,H/2; RING=300
    # The grid is anchored on the exact screen centre, so it mirrors both ways.
    for i in range(-(W//STEP//2),W//STEP//2+1):
        for j in range(-(H//STEP//2)-1,H//STEP//2+2):
            x,y=cx+i*STEP,cy+j*STEP; q=math.hypot(x-cx,y-cy)
            if q<RING-70: continue                      # clear space for the clock
            ring=math.exp(-((q-RING)/34)**2); glow=max(0,1-(q-RING)/420)**2*.28 if q>RING else 0
            t=min(1,max(ring,glow)); c=tuple(round(a+(b-a)*t) for a,b in zip(lo,hi)); r=1.3+2.6*t
            if i==0 and j==-round(RING/STEP): c,r=red,6  # one red dot at 12 o'clock
            d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=c)
    path.parent.mkdir(parents=True,exist_ok=True); im.resize((W,H),Image.LANCZOS).save(path,optimize=True)
o=pathlib.Path(sys.argv[1]); R=(215,25,33)
make((0,0,0),(30,30,30),(150,150,150),R,o/"contents/images_dark/1920x1080.png")
make((242,242,242),(214,214,214),(110,110,110),R,o/"contents/images/1920x1080.png")
(o/"metadata.json").write_text(json.dumps({"KPlugin":{"Id":"RedDotGrid","Name":"Red Dot Grid","License":"CC0-1.0","Authors":[{"Name":"Generated locally"}]}},indent=2))
