"""Adds glow, colour and lettering to the renders.  python finish.py RENDER_DIR OUT_DIR"""
import sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SRC, OUT = sys.argv[1:3]
FONT = os.environ.get("ART_FONT", "/tmp/fonts/Anton-Regular.ttf")
load = lambda n: np.asarray(Image.open(f"{SRC}/{n}.png").convert("RGB")).astype(np.float32) / 255
img = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
def blur(a, r): return np.asarray(img(a).filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255
def grade(a, gain=1.12, eyes=.9):
    h = a.shape[0]
    red = np.clip((a[..., 0] - .88) * 10, 0, 1) * np.clip((a[..., 0] - a[..., 1] - .4) * 5, 0, 1) * np.clip((a[..., 0] - a[..., 2] - .35) * 5, 0, 1)
    glow = np.stack([red, red * .06, red * .08], -1)
    a = a * gain
    a = a + blur(np.clip(a - .72, 0, 1), h * .02) * .45
    a = a * (1 - red[..., None] * np.array([0, .72, .72]))
    a = a + (blur(glow, h * .012) + blur(glow, h * .04)) * eyes
    a = np.clip(a, 0, 1); a = a + (a * a * (3 - 2 * a) - a) * .35          # contrast
    g = a.mean(-1, keepdims=True); a = g + (a - g) * 1.12                    # colour
    y, x = np.mgrid[-1:1:a.shape[0] * 1j, -1:1:a.shape[1] * 1j]
    return np.clip(a * (1 - .28 * np.clip(x * x * .6 + y * y * .6 - .3, 0, 1))[..., None], 0, 1)
def title(a, text, size, at, anchor="mm"):
    H, W = a.shape[:2]; k = H / 1080; f = ImageFont.truetype(FONT, size)
    def mask(dx=0, stroke=0):
        m = Image.new("L", (W, H)); ImageDraw.Draw(m).text((at[0] + dx, at[1]), text, font=f, fill=255, anchor=anchor, stroke_width=stroke)
        v = np.asarray(m).copy(); y0 = at[1] - size // 2                    # tape glitches: strips slide sideways
        for fy, hh, d in ((.18, .05, 14), (.47, .035, -20), (.74, .06, 10)):
            s = slice(int(y0 + fy * size), int(y0 + (fy + hh) * size)); v[s] = np.roll(v[s], int(d * k), 1)
        return v.astype(np.float32)[..., None] / 255
    sh = blur(np.repeat(mask(0, size // 12), 3, -1), size * .07)
    a = a * (1 - .85 * sh)
    a = a * (1 - mask(0, max(3, size // 22))) + np.array([.03, .01, .06]) * mask(0, max(3, size // 22))
    off = size // 26
    for dx, c in ((-off, (1, .08, .16)), (off, (.1, .85, 1))): a = a * (1 - mask(dx)) + np.array(c) * mask(dx)
    m = mask(); return a * (1 - m) + np.array([1, .98, .94]) * m

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    s = grade(load("store"), 1.04, .6); k = s.shape[0] / 1080
    img(title(s, "DON'T MEET YOURSELF", int(205 * k), (int(960 * k), int(150 * k)))).save(f"{OUT}/thumbnail-1-video-store.png")
    img(grade(load("hotel"), 1.15, .5)).save(f"{OUT}/thumbnail-2-hotel.png")
    a, b = grade(load("icon_you"), 1.12, 0), grade(load("icon_copy"), 1.3, 1.0)
    n = a.shape[0]; rng = np.random.default_rng(3)
    edge = np.empty(n); y = 0
    while y < n:                                                           # a torn, stepped seam, leaning slightly
        h = int(rng.integers(n // 40, n // 11)); edge[y:y + h] = n * (.545 - .09 * (y + h / 2) / n) + rng.integers(-n // 28, n // 28); y += h
    x = np.arange(n)[None]; e = edge[:, None]
    c = np.where((x < e)[..., None], a, b)
    w = n * .011
    c = np.where(((x > e - w) & (x < e + w))[..., None], np.array([1, .98, .94]), c)
    c = np.where(((x >= e + w) & (x < e + 1.9 * w))[..., None], np.array([1, .08, .16]), c)
    c = np.where(((x <= e - w) & (x > e - 1.9 * w))[..., None], np.array([.1, .85, 1]), c)
    img(c).resize((1024, 1024), Image.LANCZOS).save(f"{OUT}/icon.png")
