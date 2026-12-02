"""Generate ScaleShade launcher icons (Android + Windows) from the V4 logo."""
import subprocess
from pathlib import Path

from PIL import Image

OUT = Path("/home/claude/icons/out")
OUT.mkdir(parents=True, exist_ok=True)

INK, PAPER, ACCENT = "#1E2430", "#E8E4DA", "#5B6B3A"
COLORS = dict(c1="#8A8F96", c2="#C9A86A", c3="#B5582E", c4=ACCENT,
              k1="#FFFFFF", k2="#6E6250", k3="#FFFFFF", k4="#FFFFFF", pivot=INK)
MONO = dict(c1="#FFFFFF", c2="#FFFFFF", c3="#FFFFFF", c4="#FFFFFF",
            k1="#000000", k2="#000000", k3="#000000", k4="#000000", pivot="#FFFFFF", sep=True)


def glyph(c, transform="translate(50 84)"):
    st = ' stroke="#000000" stroke-width="2.5"' if c.get("sep") else ""
    return f'''<g transform="{transform}">
 <g transform="rotate(-36)"><rect x="-8" y="-40" width="16" height="40" rx="4" fill="{c['c1']}"{st}/><path d="M-8 -12h5M-8 -22h3M-8 -32h5" stroke="{c['k1']}" stroke-width="1.5"/></g>
 <g transform="rotate(-12)"><rect x="-8" y="-48" width="16" height="48" rx="4" fill="{c['c2']}"{st}/><path d="M-8 -12h5M-8 -22h3M-8 -32h5M-8 -42h3" stroke="{c['k2']}" stroke-width="1.5"/></g>
 <g transform="rotate(12)"><rect x="-8" y="-56" width="16" height="56" rx="4" fill="{c['c3']}"{st}/><path d="M-8 -12h5M-8 -22h3M-8 -32h5M-8 -42h3M-8 -52h5" stroke="{c['k3']}" stroke-width="1.5"/></g>
 <g transform="rotate(36)"><rect x="-8" y="-64" width="16" height="64" rx="4" fill="{c['c4']}"{st}/><path d="M-8 -12h5M-8 -22h3M-8 -32h5M-8 -42h3M-8 -52h5M-8 -60h3" stroke="{c['k4']}" stroke-width="1.5"/></g>
 <circle r="5" fill="{c['pivot']}"{st}/>
</g>'''


def svg(body, bg=None, rx=0):
    rect = f'<rect width="100" height="100" rx="{rx}" fill="{bg}"/>' if bg else ""
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">{rect}{body}</svg>'


def render(svg_text, name, size):
    src = OUT / f"{name}.svg"
    src.write_text(svg_text, encoding="utf-8")
    png = OUT / f"{name}_{size}.png"
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), str(src), "-o", str(png)], check=True)
    return png


# 1. Measure the glyph so it can be centred and scaled.
probe = render(svg(glyph(COLORS)), "_probe", 1000)
l, t, r, b = Image.open(probe).getbbox()
gx, gy = (l + r) / 20, (t + b) / 20          # glyph centre in 0-100 units
gw = max(r - l, b - t) / 10                    # largest side in 0-100 units
print("glyph bbox (units):", l / 10, t / 10, r / 10, b / 10)


def centred(c, target):
    """Glyph centred in the 100x100 box, largest side = target units."""
    s = target / gw
    return glyph(c, f"translate(50 50) scale({s:.4f}) translate({-gx:.3f} {-gy:.3f}) translate(50 84)")


# 2. Legacy / store icon: paper rounded square, glyph ~74 %.
legacy = svg(centred(COLORS, 74), bg=PAPER, rx=22)
# 3. Adaptive foreground: transparent, glyph inside the 66/108 safe circle.
#    Diagonal of the glyph's box must fit: ~56 units of the 100 canvas.
foreground = svg(centred(COLORS, 58))
# 4. Themed (monochrome) icon for Android 13+: white silhouette, same safe zone.
monochrome = svg(centred(MONO, 58))
# 5. Full-bleed square for the Play Store (512) – Google applies its own mask.
store = svg(centred(COLORS, 70), bg=PAPER)

for name, text in [("icon", legacy), ("foreground", foreground),
                   ("monochrome", monochrome), ("store", store)]:
    render(text, name, 1024)
render(store, "store", 512)

# Android densities: legacy icon is 48dp, adaptive layers are 108dp.
DENS = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
for d, k in DENS.items():
    render(legacy, f"ic_launcher-{d}", int(48 * k))
    render(foreground, f"ic_launcher_foreground-{d}", int(108 * k))
    render(monochrome, f"ic_launcher_monochrome-{d}", int(108 * k))

# Themed icon: keep white only (black separators become transparent).
for p in OUT.glob("*monochrome*.png"):
    im = Image.open(p).convert("RGBA")
    r, g, b, a = im.split()
    from PIL import ImageChops
    lum = im.convert("L")
    im.putalpha(ImageChops.multiply(a, lum))
    Image.merge("RGBA", (*[Image.new("L", im.size, 255)] * 3, im.split()[3])).save(p)

# Windows .ico (multi-size).
big = Image.open(render(legacy, "win", 256))
big.save(OUT / "app_icon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])

# Preview sheet: legacy, adaptive in circle / squircle mask, mono.
fg = Image.open(OUT / "foreground_1024.png").resize((324, 324))
sheet = Image.new("RGBA", (4 * 340 + 20, 360), "#FFFFFF")
sheet.paste(Image.open(OUT / "icon_1024.png").resize((324, 324)), (10, 18))
from PIL import ImageDraw
for i, shape in enumerate(["circle", "squircle"]):
    tile = Image.new("RGBA", (324, 324), PAPER)
    tile.alpha_composite(fg)
    mask = Image.new("L", (324, 324), 0)
    dr = ImageDraw.Draw(mask)
    if shape == "circle":
        dr.ellipse((27, 27, 297, 297), fill=255)
    else:
        dr.rounded_rectangle((27, 27, 297, 297), radius=80, fill=255)
    sheet.paste(tile, (10 + 340 * (i + 1), 18), mask)
mono_tile = Image.new("RGBA", (324, 324), "#3A3F44")
mono_tile.alpha_composite(Image.open(OUT / "monochrome_1024.png").resize((324, 324)))
mmask = Image.new("L", (324, 324), 0)
ImageDraw.Draw(mmask).ellipse((27, 27, 297, 297), fill=255)
sheet.paste(mono_tile, (10 + 340 * 3, 18), mmask)
sheet.save(OUT / "preview.png")
print("done")
