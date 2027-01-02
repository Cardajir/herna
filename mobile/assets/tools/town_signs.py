"""Lettering of the deli market and the diner, and the palm frond in cell 15 of the leaf atlas. Usage: town_signs.py assets
(run from mobile/). Writes textures/decal_town.png, textures/decal_diner.png and updates textures/farm_leaves.png."""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
A = sys.argv[1]; T = os.path.join(A, 'textures')
def font(n, s): return ImageFont.truetype(os.path.join(A, 'fonts', n), s)
XB, SB = 'Rubik-ExtraBold.ttf', 'Rubik-SemiBold.ttf'

def spaced(d, cx, y, text, f, fill, gap):
    w = sum(d.textlength(c, font=f) + gap for c in text) - gap; x = cx - w / 2
    for c in text: d.text((x, y), c, font=f, fill=fill, anchor='lm'); x += d.textlength(c, font=f) + gap

# shop names: gilt letters with a dark drop shadow, four rows of 1024 x 128
GOLD = (214, 172, 92)
im = Image.new('RGBA', (1024, 512), (*GOLD, 0)); d = ImageDraw.Draw(im)
for i, t in enumerate(('BUTCHER', 'BAKERY', 'CHEESE & CO', 'GREENGROCER')):
    y = i * 128 + 64; f = font(SB, 84)
    spaced(d, 516, y + 5, t, f, (16, 12, 8, 255), 15); spaced(d, 512, y, t, f, (*GOLD, 255), 15)
im.save(os.path.join(T, 'decal_town.png'), optimize=True)

# the diner: menu strip, billboard, pump dial, road shield and arrow plate on 1024 x 1024
im = Image.new('RGBA', (1024, 1024), (240, 228, 200, 255)); d = ImageDraw.Draw(im)
d.rectangle((0, 0, 1024, 204), fill=(150, 28, 22, 255))
spaced(d, 512, 104, 'BURGERS & SHAKES', font(XB, 82), (250, 236, 206, 255), 5)
y0, y1 = 205, 798; cream, red = (243, 224, 182), (176, 34, 26)
d.rectangle((0, y0, 1024, y1), fill=(*cream, 255)); c = (700, 500)
for k in range(24):   # sun rays behind the burger
    a, b = k * math.pi / 12, (k + .5) * math.pi / 12; d.polygon([c] + [(c[0] + 1300 * math.cos(t), c[1] + 1300 * math.sin(t)) for t in (a, b)], fill=(236, 190, 108, 255))
d.rectangle((0, 0, 1024, 204), fill=(150, 28, 22, 255)); spaced(d, 512, 104, 'BURGERS & SHAKES', font(XB, 82), (250, 236, 206, 255), 5)
d.rectangle((0, y1, 1024, 1024), fill=(240, 228, 200, 255))
b = Image.open(os.path.join(os.environ.get('BIG', os.path.join(A, 'icons')), 'burger.png'))   # BIG=folder of icons.gd's full-size pictures
b = b.convert('RGBA'); b = b.crop(b.getchannel('A').getbbox()); k = 500 / b.width; b = b.resize((500, int(b.height * k)), Image.LANCZOS)
sh = Image.new('RGBA', im.size, (0, 0, 0, 0)); sh.paste((70, 30, 10, 130), (470, 515 - b.height // 2 + 20), b.getchannel('A')); im.alpha_composite(sh.filter(ImageFilter.GaussianBlur(12))); im.alpha_composite(b, (480, 515 - b.height // 2)); d = ImageDraw.Draw(im)
for t, y, s in (('BIG', 330, 150), ('JUICY', 470, 138), ('BURGER', 600, 118)): d.text((44, y + 6), t, font=font(XB, s), fill=(70, 22, 12, 255), anchor='lm'); d.text((38, y), t, font=font(XB, s), fill=(*red, 255), anchor='lm')
d.rectangle((0, 690, 1024, y1), fill=(*red, 255)); spaced(d, 512, 745, 'NEXT TO THE PUMPS', font(SB, 62), (250, 236, 206, 255), 5)
# dial 0..286 x 800..1024
d.rectangle((0, 800, 286, 1024), fill=(236, 232, 220, 255)); d.rectangle((24, 826, 262, 892), fill=(24, 24, 26, 255)); d.text((143, 860), '0 7.4 0', font=font(SB, 54), fill=(240, 236, 224, 255), anchor='mm'); d.text((143, 922), 'GALLONS', font=font(SB, 34), fill=(40, 40, 44, 255), anchor='mm'); d.rectangle((24, 948, 262, 1002), fill=(*red, 255)); d.text((143, 976), 'PREMIUM', font=font(XB, 40), fill=(250, 240, 220, 255), anchor='mm')
# shield plate 307..655, arrow plate 676..1024 x 800..913
d.rectangle((300, 800, 662, 1024), fill=(22, 82, 52, 255)); d.rounded_rectangle((312, 808, 650, 1014), 16, outline=(236, 236, 226, 255), width=6); d.text((481, 866), 'DINER', font=font(XB, 74), fill=(240, 240, 232, 255), anchor='mm'); d.text((481, 956), '1 MILE', font=font(SB, 62), fill=(240, 240, 232, 255), anchor='mm')
d.rectangle((668, 800, 1024, 920), fill=(226, 168, 30, 255)); d.line((730, 857, 930, 857), fill=(24, 22, 18, 255), width=26); d.polygon([(910, 815), (985, 857), (910, 899)], fill=(24, 22, 18, 255))
im.convert('RGB').save(os.path.join(T, 'decal_diner.png'), optimize=True)

# a banknote of our own
im = Image.new('RGB', (512, 256), (150, 176, 128)); d = ImageDraw.Draw(im); ink = (38, 74, 46)
for i in range(0, 760, 9): d.line([(i, 0), (i - 256, 256)], fill=(138, 166, 116), width=2); d.line([(i - 256, 0), (i, 256)], fill=(142, 169, 121), width=2)
d.rectangle((12, 12, 499, 243), outline=ink, width=7); d.rectangle((26, 26, 485, 229), outline=ink, width=2)
for k in range(5): d.ellipse((176 - k * 5, 40 - k * 3, 336 + k * 5, 216 + k * 3), outline=(60, 98, 62), width=2)
c = Image.open(os.path.join(A, 'icons', 'crown.png')).convert('RGBA'); c = c.crop(c.getchannel('A').getbbox()).resize((96, 76), Image.LANCZOS); im.paste(Image.new('RGB', c.size, ink), (208, 90), c.getchannel('A'))
for x, y in ((74, 62), (438, 62), (74, 194), (438, 194)): d.text((x, y), '10', font=font(XB, 62), fill=ink, anchor='mm')
im.save(os.path.join(T, 'decal_bill.png'), optimize=True)

# palm frond, stem at the bottom centre: leaflets from a dark one behind to light ones in front
R = random.Random(5); K = 6; S = 256 * K; base = (74, 92, 42)
im = Image.new('RGBA', (S, S), (*base, 0)); d = ImageDraw.Draw(im)
for side in (-1, 1):
    for i in range(27):
        t = i / 26; y = S * (.93 - .86 * t); w = S * (.47 * math.sin(math.pi * min(1, .16 + .84 * t) ** .82) ** .7 + .02) * R.uniform(.9, 1.04); rise = S * (.05 + .13 * t); k = R.uniform(.72, 1.18)
        a = (S / 2, y); tip = (S / 2 + side * w, y - rise + S * R.uniform(-.008, .012)); mid = (S / 2 + side * w * .5, y - rise * .72); h = S * .0092
        d.polygon([(a[0], a[1] - h * .5), (mid[0], mid[1] - h), tip, (mid[0], mid[1] + h), (a[0], a[1] + h * .5)], fill=tuple(int(min(255, c * k)) for c in base) + (255,))
        d.line([a, mid, tip], fill=tuple(int(min(255, c * k * 1.28)) for c in base) + (255,), width=K // 2)
d.line([(S / 2, S), (S / 2, S * .06)], fill=(140, 138, 70, 255), width=int(K * 2.2))
al = im.getchannel('A'); rgb = Image.new('RGB', im.size, base); rgb.paste(im.convert('RGB'), mask=al)
cell = rgb.resize((256, 256), Image.LANCZOS).convert('RGBA'); cell.putalpha(al.resize((256, 256), Image.BOX).point(lambda v: min(255, int(v * 1.5))))
p = os.path.join(T, 'farm_leaves.png'); at = Image.open(p).convert('RGBA'); at.paste(cell, (768, 768)); at.save(p)
