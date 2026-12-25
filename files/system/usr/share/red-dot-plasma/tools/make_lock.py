#!/usr/bin/env python3
"""Plain dot grid for the lock screen (no ring behind the password box). Usage: make_lock.py OUT.png"""
import sys
from PIL import Image,ImageDraw
W,H,S=1920,1080,4; im=Image.new("RGB",(W*S,H*S)); d=ImageDraw.Draw(im)
for i in range(-40,41):
    for j in range(-23,24):
        x,y=W/2+i*24,H/2+j*24; r=1.5; d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=(42,42,42))
im.resize((W,H),Image.LANCZOS).save(sys.argv[1],optimize=True)
