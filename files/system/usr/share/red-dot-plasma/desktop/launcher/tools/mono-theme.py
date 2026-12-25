#!/usr/bin/env python3
"""Monochrome version of the current icon theme, for the dock and the rest of the desktop.
  mono-theme.py on      make what is missing and switch to it
  mono-theme.py off     back to the colour theme
  mono-theme.py sync    add icons of newly installed apps, if monochrome is on
  mono-theme.py build   only make the icons
  mono-theme.py state   print on or off
Only app icons change. The theme is <your theme>-mono in ~/.local/share/icons. Needs python3-numpy, python3-pil, python3-pyqt6."""
import sys, os, re, glob, shutil, subprocess, fcntl, configparser, pathlib
HOME = pathlib.Path.home(); DATA = pathlib.Path(os.environ.get("XDG_DATA_HOME") or HOME/".local/share"); CONF = pathlib.Path(os.environ.get("XDG_CONFIG_HOME") or HOME/".config")
DIRS = [str(DATA)] + [d for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
SIZES = (32, 48, 64, 128, 256)

def current():
    for f in (CONF/"kdeglobals", CONF/"kdedefaults/kdeglobals"):
        c = configparser.RawConfigParser(strict=False, delimiters=("=",)); c.optionxform = str
        try: c.read_string(f.read_text())
        except (OSError, configparser.Error): continue
        if c.has_option("Icons", "Theme"): return c.get("Icons", "Theme")
    return "breeze"

def is_ours(theme):      # a theme that only happens to be called something-mono is left alone
    return theme.endswith("-mono") and (DATA/"icons"/theme/"BASE").exists()

def names():
    out = set()
    for d in dict.fromkeys(DIRS + ["/var/lib/flatpak/exports/share", "/var/lib/snapd/desktop"]):
        for f in glob.glob(f"{d}/applications/**/*.desktop", recursive=True):
            try: t = open(f, errors="ignore").read().split("\n[Desktop Action")[0]
            except OSError: continue
            if re.search(r"^NoDisplay=true", t, re.M): continue
            m = re.search(r"^Icon=(.+)", t, re.M)
            if m and "/" not in m[1] and not m[1].endswith("-symbolic"): out.add(m[1].strip())
    return out

def mono(a):
    """RGBA array of a square icon -> L image of its glyph, centred on a 512 canvas. Same steps as shaders/mono.vert."""
    import numpy as np
    from PIL import Image
    S = a.shape[0]; rgb = a[..., :3]/255.; al = a[..., 3]/255.; on = al > .6
    if on.mean() < .005: return None
    ys, xs = np.where(on); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1; w, h = x1-x0, y1-y0
    W = np.array([.3, .5, .2]); dist = lambda d: np.sqrt((d*d*W).sum(-1)); Y, X = np.mgrid[0:S, 0:S]+.5
    r = .5 if on[min(S-1, int(y0+h*.06)), x0:x1].mean() < .6 else .24; rr = r*w
    qx = abs(X-(x0+x1)/2)-w/2+rr; qy = abs(Y-(y0+y1)/2)-h/2+rr
    dep = (rr-np.hypot(np.maximum(qx, 0), np.maximum(qy, 0))-np.minimum(np.maximum(qx, qy), 0))/w; dep[al < .9] = 0
    plate = on.sum()/(w*h) > .74 and .85 < w/h < 1.18; m = None
    if plate:
        t = (Y-y0)/h; ring = (dep > .1) & (dep < .15); A, B = ring & (t < .32), ring & (t > .68)
        plate = A.sum() > 8 and B.sum() > 8
    if plate:
        c0, c1 = np.median(rgb[A], 0), np.median(rgb[B], 0); plate = dist(c0-c1) < .235
    if plate:
        y = np.clip((t-.2)/.6, 0, 1)[..., None]; d = dist(rgb-c0*(1-y)-c1*y); inside = dep > .105; v = d[inside & (d > .1)]
        plate = inside.sum()*.015 < v.size < inside.sum()*.85
    if plate:
        top = max(.12, np.percentile(v, 80)); m = np.clip((d-top*.2)/(top*.65), 0, 1)**.8*np.clip((dep-.1)/.015, 0, 1)
    else:
        g = rgb @ np.array([.3, .59, .11]); lo, hi = np.percentile(g[on], [5, 95])
        m = al*(1 if hi-lo < .12 else .3+.7*np.clip((g-lo)/max(hi-lo, .01), 0, 1))
    ys, xs = np.where(m > .25)
    if not len(xs): return None
    bx, by = xs.max()+1-xs.min(), ys.max()+1-ys.min(); cx, cy = (xs.max()+1+xs.min())/2, (ys.max()+1+ys.min())/2
    k = max(max(bx, by)/.52, (bx*bx+by*by)**.5/.67, .6*S)/512
    return Image.fromarray((m*255).astype("uint8")).transform((512, 512), Image.Transform.AFFINE, (k, 0, cx-256*k, 0, k, cy-256*k), Image.Resampling.BICUBIC)

def build(base, out):
    need = names(); made = out/"256/apps"
    if (out/"BASE").exists() and (out/"BASE").read_text() != base: shutil.rmtree(out)
    skip = set((out/"SKIPPED").read_text().split("\n")) if (out/"SKIPPED").exists() else set()
    todo = sorted(n for n in need if n not in skip and not (made/f"{n}.png").exists())
    if not todo: return 0
    os.environ["QT_QPA_PLATFORM"] = "offscreen"; os.environ.pop("QT_SCALE_FACTOR", None)
    import numpy as np
    from PIL import Image, ImageDraw
    from PyQt6.QtGui import QGuiApplication, QIcon, QImage
    app = QGuiApplication([]); QIcon.setThemeSearchPaths([f"{d}/icons" for d in DIRS] + [str(HOME/".icons"), "/var/lib/flatpak/exports/share/icons", "/usr/share/icons"]); QIcon.setThemeName(base)
    disc = Image.new("RGBA", (1024, 1024)); d = ImageDraw.Draw(disc); d.ellipse((46, 46, 978, 978), fill=(57, 57, 60, 255)); d.ellipse((54, 54, 970, 970), fill=(27, 27, 30, 255)); disc = disc.resize((512, 512), Image.Resampling.LANCZOS)
    for s in SIZES: (out/f"{s}/apps").mkdir(parents=True, exist_ok=True)
    count = 0
    for n in todo:
        icon = QIcon.fromTheme(n); im = icon.pixmap(256, 256).toImage() if not icon.isNull() else QImage()
        g = None
        if not im.isNull():
            im = im.convertToFormat(QImage.Format.Format_RGBA8888); p = im.constBits(); p.setsize(im.sizeInBytes())
            a = np.frombuffer(p, "uint8").reshape(im.height(), im.bytesPerLine())[:, :im.width()*4].reshape(im.height(), im.width(), 4)
            q = Image.new("RGBA", (256, 256)); src = Image.fromarray(a.copy()); f = 256/max(src.size)
            if f != 1: src = src.resize((max(1, round(src.width*f)), max(1, round(src.height*f))), Image.Resampling.LANCZOS)
            q.paste(src, ((256-src.width)//2, (256-src.height)//2)); g = mono(np.asarray(q))
        if g is None: skip.add(n); continue
        pic = disc.copy(); white = Image.new("RGBA", (512, 512), (255, 255, 255, 255)); white.putalpha(g); pic.alpha_composite(white)
        for s in SIZES:     # the big one last: it marks the icon as done
            pic.resize((s, s), Image.Resampling.LANCZOS).save(out/f"{s}/apps/{n}.png")
        count += 1
    (out/"BASE").write_text(base); (out/"SKIPPED").write_text("\n".join(sorted(skip)))
    (out/"index.theme").write_text(f"[Icon Theme]\nName={base} mono\nComment=Monochrome app icons, made by NonDot Launcher\nInherits={base},hicolor\nFollowsColorScheme=true\nDirectories=" + ",".join(f"{s}/apps" for s in SIZES) + "\n" +
        "".join(f"\n[{s}/apps]\nContext=Applications\nSize={s}\nType=Scalable\nMinSize={lo}\nMaxSize={hi}\n" for s, lo, hi in ((32, 8, 32), (48, 33, 48), (64, 49, 64), (128, 65, 128), (256, 129, 512))))
    return count

def switch(theme):
    tool = next((t for p in ("/usr/lib/*/libexec", "/usr/libexec", "/usr/lib/*/libexec/kf6", "/usr/lib") for t in glob.glob(p+"/plasma-changeicons")), None) or shutil.which("plasma-changeicons")
    if not tool: sys.exit("plasma-changeicons was not found")
    subprocess.run([tool, theme], check=True)

def main(cmd):
    theme = current(); on = is_ours(theme)
    if cmd == "state": print("on" if on else "off"); return
    if cmd not in ("on", "off", "sync", "build"): sys.exit(__doc__)
    lock = open(pathlib.Path(os.environ.get("XDG_RUNTIME_DIR") or "/tmp")/f"mono-theme-{os.getuid()}.lock", "w"); fcntl.flock(lock, fcntl.LOCK_EX)   # quick clicks wait for each other
    theme = current(); on = is_ours(theme); base = theme[:-5] if on else theme; out = DATA/"icons"/f"{base}-mono"
    if cmd == "off":
        if on: switch(base)
    elif cmd == "build" or cmd == "on" or on:
        new = build(base, out); print("new icons:", new)
        if cmd == "on" and not on: switch(out.name)
        elif cmd == "sync" and new: subprocess.run(["dbus-send", "--session", "--type=signal", "/KIconLoader", "org.kde.KIconLoader.iconChanged", "int32:0"])
main(sys.argv[1] if len(sys.argv) > 1 else "")
