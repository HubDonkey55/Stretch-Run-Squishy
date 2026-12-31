# HUD 그림(아이콘, 주아 글씨, 무늬)을 게임이 읽는 데이터(src/hudart/*.luau)로 바꿉니다. 로블록스에 이미지를 올리지 않습니다.
# 실행: python assets/ui/pack_images.py 아이콘폴더 주아글꼴.ttf   (Pillow 필요. 아이콘은 render_icons.py로 먼저 그립니다)
# 글꼴: 주아(Jua), Copyright 2018 The Jua Project Authors, SIL Open Font License 1.1
import os, random, sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
SRC, FONT = sys.argv[1:3]; HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "..", "src", "hudart"); PNG = os.path.join(HERE, "png")
os.makedirs(OUT, exist_ok=True); os.makedirs(PNG, exist_ok=True)
PLUM = (53, 23, 45)

def outlined(im, px):  # 바깥으로 px만큼 둥근 테두리
    a = im.getchannel("A"); big = Image.new("L", im.size, 0)
    for k in range(24):
        import math
        big = ImageChops.lighter(big, ImageChops.offset(a, round(px * math.cos(k * math.pi / 12)), round(px * math.sin(k * math.pi / 12))))
    out = Image.new("RGBA", im.size, PLUM + (0,)); out.putalpha(big.filter(ImageFilter.GaussianBlur(0.8))); out.alpha_composite(im); return out
def icon(name, size=144, line=11):
    im = Image.open(os.path.join(SRC, name + "_raw.png")).convert("RGBA"); im = im.crop(im.getbbox()); side = max(im.size) + line * 2 + 6
    c = Image.new("RGBA", (side, side), PLUM + (0,)); c.paste(im, ((side - im.width) // 2, (side - im.height) // 2)); return outlined(c, line).resize((size, size), Image.LANCZOS)
def word(text, height, fill, line):  # 4배로 그려 줄이면 가장자리가 매끈합니다
    f = ImageFont.truetype(FONT, height * 4); b = f.getbbox(text); p = line * 4 + 6
    c = Image.new("RGBA", (b[2] - b[0] + p * 2, b[3] - b[1] + p * 2 + line * 4), PLUM + (0,)); d = ImageDraw.Draw(c)
    d.text((p - b[0], p - b[1]), text, font=f, fill=fill + (255,)); body = outlined(c, line * 4)
    shade = Image.new("RGBA", c.size, PLUM + (0,)); shade.alpha_composite(body.point(lambda v: v), (0, 0)); low = Image.new("RGBA", c.size, PLUM + (0,)); low.putalpha(body.getchannel("A"))
    out = Image.new("RGBA", c.size, PLUM + (0,)); out.alpha_composite(ImageChops.offset(low, 0, line * 3)); out.alpha_composite(shade)  # 아래로 두께
    out = out.crop(out.getbbox()); return out.resize((round(out.width / 4), round(out.height / 4)), Image.LANCZOS)
def facets(w=560, h=132, cell=68, seed=5):  # 옅은 세모 무늬. 크게 그려 줄여 가장자리를 매끈하게
    w, h, cell = w * 2, h * 2, cell * 2
    r = random.Random(seed); nx, ny = w // cell + 2, h // cell + 2; im = Image.new("RGBA", (w, h), (255, 255, 255, 0)); d = ImageDraw.Draw(im)
    pt = [[(x * cell - cell / 2 + r.uniform(-44, 44), y * cell - cell / 2 + r.uniform(-44, 44)) for x in range(nx + 1)] for y in range(ny + 1)]
    for y in range(ny):
        for x in range(nx):
            a, b, c, e = pt[y][x], pt[y][x + 1], pt[y + 1][x], pt[y + 1][x + 1]
            for t in ((a, b, c), (b, e, c)): v = r.choice((0, 14, 26, 40, 54, -14, -26)); d.polygon(t, fill=(255, 255, 255, v) if v >= 0 else PLUM + (-v,))
    return im.resize((w // 4, h // 4), Image.LANCZOS)

def save(name, im):
    im = im.convert("RGBA"); im.save(os.path.join(PNG, name + ".png")); raw = im.tobytes(); idx = [raw[i:i + 4] for i in range(0, len(raw), 4)]; used = sorted(set(idx))
    if len(used) > 90:  # 색이 많으면 90가지로 줄입니다
        q = im.quantize(90, method=Image.Quantize.FASTOCTREE, dither=0); pal = q.getpalette("RGBA"); idx = [bytes(pal[v * 4:v * 4 + 4]) for v in q.tobytes()]; used = sorted(set(idx))
    at = {v: i for i, v in enumerate(used)}
    colors = "".join("%02x%02x%02x%02x" % (tuple(v) if v[3] > 3 else PLUM + (0,)) for v in used); px = "".join(chr(35 + at[v]) for v in idx)
    src = f"--!strict\n-- {name}: assets/ui/pack_images.py가 만든 그림입니다. 직접 고치지 마세요.\nreturn {{ w = {im.width}, h = {im.height}, colors = \"{colors}\", pixels = [==[{px}]==] }}\n"
    assert len(used) <= 91 and len(src) < 199000 and px.count("]==]") == 0; open(os.path.join(OUT, name + ".luau"), "w", newline="\n").write(src); print(name, im.size, len(used), "색", len(src) // 1000, "KB")
WHITE, GREEN = (255, 255, 255), (196, 240, 178)
for n in ("coin", "shop", "squishy"): save(n, icon(n))
for n, t, h, c, l in (("word_shop", "상점", 62, WHITE, 6), ("word_index", "도감", 62, WHITE, 6), ("word_speed", "속도", 46, WHITE, 5), ("sub_shop", "속도 강화", 30, GREEN, 4), ("sub_index", "사전", 30, GREEN, 4)): save(n, word(t, h, c, l))
save("facets", facets())
