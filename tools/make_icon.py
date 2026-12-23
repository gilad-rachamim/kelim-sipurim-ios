# -*- coding: utf-8 -*-
"""אייקון: קטר אדום על שמיים חמאה-כתומים, ירח שעולה כמו קיטור. מצויר ב-4x ומוקטן."""
import os
from PIL import Image, ImageDraw
S = 4096
im = Image.new('RGB', (S, S))
d = ImageDraw.Draw(im)
top, bot = (255, 196, 92), (255, 226, 150)
for y in range(S):
    t = y / S
    d.line([(0, y), (S, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bot)))
def p(*v): return [x * 4 for x in v]
soil, red, cream = (61, 33, 23), (194, 48, 36), (255, 244, 220)
# ירח בתור קיטור
m = Image.new('L', (S, S), 0)
md = ImageDraw.Draw(m)
md.ellipse(p(600, 70, 860, 330), fill=255)
md.ellipse(p(670, 40, 920, 290), fill=0)
im.paste(cream, (0, 0), m)
for c in [(330, 358, 34), (420, 295, 52), (545, 250, 64)]:
    d.ellipse(p(c[0]-c[2], c[1]-c[2], c[0]+c[2], c[1]+c[2]), fill=cream)
# תא הנהג
d.rounded_rectangle(p(540, 400, 860, 780), 60*4, fill=red)
d.rounded_rectangle(p(505, 372, 895, 440), 34*4, fill=soil)
d.rounded_rectangle(p(610, 490, 790, 640), 40*4, fill=cream)
# דוד וארובה
d.rounded_rectangle(p(170, 545, 620, 780), 100*4, fill=red)
d.polygon(p(260, 545, 360, 545, 385, 430, 235, 430), fill=soil)
d.rounded_rectangle(p(215, 400, 405, 450), 22*4, fill=soil)
d.rectangle(p(430, 545, 470, 780), fill=(255, 204, 77))
d.ellipse(p(150, 610, 230, 690), fill=(255, 204, 77))
d.rounded_rectangle(p(140, 750, 890, 815), 30*4, fill=soil)
d.polygon(p(140, 800, 250, 800, 250, 885, 80, 885), fill=soil)
# גלגלים
for x, r in [(340, 85), (510, 85), (730, 120)]:
    y = 900 - r
    d.ellipse(p(x-r, y-r, x+r, y+r), fill=soil)
    d.ellipse(p(x-r*.42, y-r*.42, x+r*.42, y+r*.42), fill=(255, 204, 77))
d.rectangle(p(0, 896, 1024, 1024), fill=soil)
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'Assets.xcassets', 'AppIcon.appiconset', 'icon.png')
im.resize((1024, 1024), Image.LANCZOS).save(out)
