"""make_logo.py <folder with logo_*.png from dev/logo.gd> <out folder>: turns the violet of the Black Dragon into fire, and makes every size."""
import sys, io, struct, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
src, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)

def fire(im, far=1.0):
    im = im.convert('RGBA'); alpha = im.getchannel('A'); h = np.array(im.convert('RGB').convert('HSV')).astype(int)
    m = (h[..., 0] > 160) & (h[..., 0] < 236) & (h[..., 1] > 24)          # violet
    lit = m & (h[..., 2] > 170); dark = m & ~lit
    h[..., 0] = np.where(lit, 18, np.where(dark, 250, h[..., 0])); h[..., 1] = np.where(lit, np.clip(h[..., 1] * 1.5, 0, 255), np.where(dark, h[..., 1] * 0.75, h[..., 1]))
    o = Image.fromarray(h.astype('uint8'), 'HSV').convert('RGB'); o.putalpha(alpha); return o

def find_eye(im):
    """The middle of the brightest violet of the head, before it is recoloured."""
    h = np.array(im.convert('RGB').convert('HSV')).astype(int); s = im.width; m = (h[..., 0] > 195) & (h[..., 0] < 232) & (h[..., 1] > 40) & (h[..., 1] < 140) & (h[..., 2] > 225); m[int(s * .5):] = False
    ys, xs = np.nonzero(m); return (int(np.median(xs)), int(np.median(ys))) if len(xs) else None

def eye(im, at, r):
    """A yellow eye with a slit, and its glow: the one thing to look at when it is small."""
    s = 4; w = Image.new('RGBA', (im.width * s, im.height * s)) if im.width < 600 else Image.new('RGBA', (im.width * 2, im.height * 2)); s = w.width // im.width; d = ImageDraw.Draw(w); x, y = at[0] * s, at[1] * s; r *= s
    glow = Image.new('RGBA', im.size); ImageDraw.Draw(glow).ellipse([at[0] - r / s * 2.1, at[1] - r / s * 2.1, at[0] + r / s * 2.1, at[1] + r / s * 2.1], fill=(255, 150, 30, 150)); im = Image.alpha_composite(im, Image.composite(glow.filter(ImageFilter.GaussianBlur(r / s * .8)), Image.new('RGBA', im.size), im.getchannel('A')))
    d.pieslice([x - r * 1.18, y - r * 1.18, x + r * 1.18, y + r * 1.18], -28, 196, fill=(24, 8, 10, 255)); d.pieslice([x - r, y - r, x + r, y + r], -22, 190, fill=(255, 206, 58, 255)); d.pieslice([x - r * .8, y - r * .66, x + r * .8, y + r * .94], -20, 188, fill=(255, 234, 120, 255)); d.ellipse([x - r * .30, y - r * .28, x + r * .10, y + r * .86], fill=(24, 8, 10, 255))
    return Image.alpha_composite(im, w.resize(im.size, Image.LANCZOS))

def make(name):
    raw = Image.open(f'{src}/logo_{name}.png').convert('RGBA'); return raw
icon = make('icon'); at = find_eye(icon); print('eye', at); far = .66; at2 = tuple(int(512 + (v - 512) * far) for v in at)
full = eye(fire(icon), at, 50).convert('RGB'); front = eye(fire(make('front')), at2, 50 * far); back = make('back').convert('RGB')
full = ImageEnhance.Contrast(full).enhance(1.06)
full.save(f'{out}/logo_1024.png'); full.resize((512, 512), Image.LANCZOS).save(f'{out}/store_512.png'); full.resize((192, 192), Image.LANCZOS).save(f'{out}/main.png'); full.resize((256, 256), Image.LANCZOS).save(f'{out}/icon.png')
front.resize((432, 432), Image.LANCZOS).save(f'{out}/front.png'); back.resize((432, 432), Image.LANCZOS).save(f'{out}/back.png')
Z = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]; D = []
for z in Z: b = io.BytesIO(); full.resize((z, z), Image.LANCZOS).save(b, 'PNG'); D.append(b.getvalue())
o = 6 + 16 * len(Z); head = struct.pack('<3H', 0, 1, len(Z)); body = b''
for z, d in zip(Z, D): head += struct.pack('<4B2H2I', z % 256, z % 256, 0, 0, 1, 32, len(d), o + len(body)); body += d
open(f'{out}/icon.ico', 'wb').write(head + body)
