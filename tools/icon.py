# Generates BASIRA AI launcher icons (navy + electric blue eye with sound waves).
import os, math
from PIL import Image, ImageDraw, ImageFilter
S = 1024
NAVY = (8, 24, 58); NAVY2 = (14, 42, 100); BLUE = (30, 144, 255); WHITE = (255, 255, 255)

def eye(size, with_bg):
    k = 4
    W = size * k
    img = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if with_bg:
        for y in range(W):
            t = y / W
            c = tuple(int(NAVY[i] * (1 - t) + NAVY2[i] * t) for i in range(3))
            d.line([(0, y), (W, y)], fill=c + (255,))
    # content scaled to safe zone
    sc = 0.64 if not with_bg else 0.72
    cx = cy = W / 2
    ew, eh = W * sc / 2, W * sc * 0.30
    # eye outline (two arcs)
    pts_top = [(cx - ew + 2 * ew * i / 80, cy - eh * math.sin(math.pi * i / 80) ** 0.8) for i in range(81)]
    pts_bot = [(cx + ew - 2 * ew * i / 80, cy + eh * math.sin(math.pi * i / 80) ** 0.8) for i in range(81)]
    poly = pts_top + pts_bot
    d.polygon(poly, fill=WHITE)
    d.line(poly + [poly[0]], fill=BLUE, width=int(W * 0.028), joint="curve")
    r = eh * 0.95
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=BLUE)
    r2 = r * 0.5
    d.ellipse([cx - r2, cy - r2, cx + r2, cy + r2], fill=NAVY)
    r3 = r2 * 0.32
    d.ellipse([cx - r * 0.38 - r3, cy - r * 0.38 - r3, cx - r * 0.38 + r3, cy - r * 0.38 + r3], fill=WHITE)
    return img.resize((size, size), Image.LANCZOS)

os.makedirs("assets/icon", exist_ok=True)
eye(1024, True).save("assets/icon/icon.png")
eye(512, True).save("assets/icon/icon_512.png")
res = "android/app/src/main/res"
for name, px in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
    p = f"{res}/mipmap-{name}"; os.makedirs(p, exist_ok=True)
    eye(px, True).convert("RGB").save(f"{p}/ic_launcher.png")
for name, px in (("mdpi", 108), ("hdpi", 162), ("xhdpi", 216), ("xxhdpi", 324), ("xxxhdpi", 432)):
    p = f"{res}/drawable-{name}"; os.makedirs(p, exist_ok=True)
    eye(px, False).save(f"{p}/ic_launcher_foreground.png")
os.makedirs(f"{res}/mipmap-anydpi-v26", exist_ok=True)
open(f"{res}/mipmap-anydpi-v26/ic_launcher.xml", "w").write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
''')
os.makedirs(f"{res}/values", exist_ok=True)
open(f"{res}/values/colors.xml", "w").write('''<?xml version="1.0" encoding="utf-8"?>
<resources><color name="ic_launcher_background">#0B1E4A</color></resources>
''')
