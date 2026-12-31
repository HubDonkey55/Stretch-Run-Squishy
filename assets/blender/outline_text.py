# 간판 글씨의 외곽선을 글꼴에서 뽑아 sign_text.json에 저장합니다. 문구나 글꼴을 바꿀 때만 실행하세요.
# 준비: pip install fonttools brotli shapely, 그리고 글꼴 파일(.ttf .otf .woff2. 여러 개로 나뉜 것도 됨)
# 실행: python assets/blender/outline_text.py LobbySignText "말랑이 베이커리" 가로 높이 글꼴파일...
# 여러 줄: 문구는 "World 1|베이커리 마을"처럼 |로 나누고, 높이도 "2.1,3.7"처럼 줄마다 적습니다. 가로를 넓히려면 높이 뒤에 x1.2처럼 붙입니다(예: "2.4,4.3x1.2").
# 그다음 make_bakery_set.py -- save 이름 으로 모델을 다시 만듭니다.
# 지금 글꼴: 주아(Jua), Copyright 2018 The Jua Project Authors, SIL Open Font License 1.1
import json, os, sys
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont
from shapely import affinity
from shapely.geometry import Polygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

def glyph(glyphs, name, n=4):  # 곡선을 n번 꺾은 선으로 바꾼 다각형
    pen = DecomposingRecordingPen(glyphs); glyphs[name].draw(pen); rings, cur = [], []
    for op, a in pen.value:
        if op == "moveTo": cur = [a[0]]
        elif op == "lineTo": cur.append(a[0])
        elif op == "curveTo":
            p, (b, c, d) = cur[-1], a
            for i in range(1, n + 1):
                t = i / n; u = 1 - t; cur.append(tuple(u**3 * p[k] + 3 * u * u * t * b[k] + 3 * u * t * t * c[k] + t**3 * d[k] for k in (0, 1)))
        elif op == "qCurveTo":
            for j in range(len(a) - 1):
                p, q = cur[-1], a[j]; e = a[-1] if j == len(a) - 2 else tuple((a[j][k] + a[j + 1][k]) / 2 for k in (0, 1))
                for i in range(1, n + 1):
                    t = i / n; u = 1 - t; cur.append(tuple(u * u * p[k] + 2 * u * t * q[k] + t * t * e[k] for k in (0, 1)))
        elif len(cur) > 2: rings.append(cur)
    area = lambda c: sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(c, c[1:] + c[:1])) / 2
    rings.sort(key=lambda c: -abs(area(c))); shape = Polygon()
    for c in rings: q = Polygon(c).buffer(0); shape = shape.union(q) if area(c) * area(rings[0]) > 0 else shape.difference(q)
    return shape

def outline(text, width, height, files):
    fonts = [TTFont(f) for f in files]; x, parts = 0, []
    for ch in text:
        f = next(f for f in fonts if ord(ch) in f.getBestCmap()); g = f.getBestCmap()[ord(ch)]; em = f["head"].unitsPerEm; w = f["hmtx"][g][0] / em
        if ch == " ": x += w * 0.8; continue
        parts.append(affinity.translate(affinity.scale(glyph(f.getGlyphSet(), g), 1 / em, 1 / em, origin=(0, 0)), x, 0)); x += w
    a = unary_union(parts).bounds; k = min(width / (a[2] - a[0]), height / (a[3] - a[1]))
    return [affinity.scale(affinity.translate(p, -(a[0] + a[2]) / 2, -a[1]), k, k, origin=(0, 0)) for p in parts]

def lines(text, width, heights, files, gap=0.75):  # 아래 줄부터 쌓는다. (글자, 모서리를 둥글릴 폭) 목록
    out, z = [], 0
    for line, h in reversed(list(zip(text.split("|"), heights.split(",")))):
        h, wide = (float(v) for v in (h + "x1").split("x")[:2]); parts = [affinity.scale(p, wide, 1, origin=(0, 0)) for p in outline(line, width / wide, h, files)]
        out += [(affinity.translate(p, 0, z), round(min(0.2, 0.2 * h / 6.3), 3)) for p in parts]; z += unary_union(parts).bounds[3] + gap
    return out

def rings(shape, tol):  # 바깥선은 반시계, 구멍은 시계 방향
    shape = shape.simplify(tol); out = []
    for p in getattr(shape, "geoms", [shape]):
        if p.area > 0.02: p = orient(p); out.append([[(round(x, 3), round(z, 3)) for x, z in r.coords[:-1]] for r in (p.exterior, *p.interiors)])
    return out

if __name__ == "__main__":
    name, text, width, height, *files = sys.argv[1:]; parts = lines(text, float(width), height, files)
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sign_text.json"); data = json.load(open(path, encoding="utf-8")) if os.path.exists(path) else {}
    solid = lambda s: unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > 0.5]) for p in getattr(s, "geoms", [s])])  # 너무 작은 구멍은 메운다
    # face: 앞 글자(모서리를 둥글릴 만큼 안쪽), back: 뒤에 대는 테두리 판
    data[name] = {"text": text, "face": [], "bevel": [], "back": rings(solid(unary_union([p.buffer(0.45, quad_segs=2) for p, _ in parts])), 0.06)}
    for p, b in parts: r = rings(p.buffer(-1.1 * b, quad_segs=2), 0.225 * b); data[name]["face"] += r; data[name]["bevel"] += [b] * len(r)
    json.dump(data, open(path, "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
    print(name, {k: sum(len(r) for p in v for r in p) for k, v in data[name].items() if k in ("face", "back")})
