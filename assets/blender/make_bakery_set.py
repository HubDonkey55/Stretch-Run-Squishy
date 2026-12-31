# 1구역 베이커리의 나머지 물체와 로비 입구 간판을 한꺼번에 만듭니다. (벽, 기둥, 나무, 받침대, 진열장, 오븐, 포대는 각자의 make_*.py)
# 저장까지: blender -b -P assets/blender/make_bakery_set.py -- save [이름 ...]
# Blender 안에서: 이 파일을 실행하면 BUILD의 함수를 하나씩 부를 수 있습니다. 예) build("CandyLamp", (0, 0, 0))
import bpy, math, os, sys
HERE = os.path.dirname(os.path.abspath(globals().get("__file__") or "")) if globals().get("__file__") else globals()["KIT_DIR"]
exec(compile(open(os.path.join(HERE, "kit.py"), encoding="utf-8").read(), "kit.py", "exec"))
sin, cos, rad = math.sin, math.cos, math.radians

def icing_strip(m, half, top, y, waves=1.55, drop=0.75, n=32):
    """판 위쪽을 덮고 흘러내린 아이싱. top(x)는 판의 윗선."""
    xs = [-half + 2 * half * i / n for i in range(n + 1)]
    low = lambda x: top(x) - 0.55 - drop * (0.5 + 0.5 * cos(x * waves)) * (0.7 + 0.3 * sin(x * 0.7))
    m.plate([(x, low(x)) for x in xs] + [(x, top(x) + 0.35) for x in reversed(xs)], -y, y, "icing")

# ── 차양 30 x 16 x 10 ─────────────────────────────────────────────────
def awning(m):
    W, N = 30.0, 10; w = W / N
    line = [(4.75, 15.35), (2.6, 14.35), (0, 13.45), (-2.6, 12.8), (-4.7, 12.45)]  # 뒤에서 앞으로 처지는 천
    for i in range(N):
        a = -W / 2 + w * i; b = a + w; c = "pink" if i % 2 == 0 else "icing"; mid = (a + b) / 2
        m.stack([[(a, y, z), (b, y, z), (b, y, z + 0.3), (mid, y, z + 0.52), (a, y, z + 0.3)] for y, z in line], c)
        fl = [(a, 12.72), (a, 11.75)] + [(mid - w / 2 * cos(math.pi * k / 5), 11.75 - 1.0 * sin(math.pi * k / 5)) for k in range(1, 5)] + [(b, 11.75), (b, 12.72)]
        m.plate(fl, -5.0, -4.66, c)
    m.box(0, 4.4, 14.75, 29.4, 0.6, 0.6, "cream"); m.box(0, -4.2, 11.95, 29.4, 0.5, 0.5, "cream")
    for s in (-1, 1):
        m.tube([(s * 14.3, 4.4, 14.95), (s * 14.3, 0, 13.15), (s * 14.3, -4.3, 12.15)], 0.24, "cream", 5)
        for y, top in ((-4.2, 12.1), (4.4, 14.9)):
            m.lathe([(0.95, 0), (0.95, 0.5), (0.62, 0.95)], "choco", 8, move(s * 14.2, y))
            m.candy(s * 14.2, y, 0.9, top, 0.42, n=6, seg=7, turns=0.75)
        m.ball(s * 14.2, -4.2, 13.6, 0.75, color="frost", n=8, m=5)

# ── 말랑이 둥지: 타르트 바구니, 지름 14.5 x 높이 3 ─────────────────────
def nest(m):
    m.stack([oval(r, r, z, 36, wave=wv, k=18) for r, z, wv in ((5.7, 0, 0.012), (6.75, 1.5, 0.022), (7.05, 2.0, 0.022), (6.75, 2.35, 0.018), (6.1, 2.2, 0.0), (5.6, 1.5, 0.0))],
            ["crust_dark", "crust", "cookie", "cookie", "crust"])
    m.lathe([(5.7, 1.1), (5.85, 1.75), (5.0, 2.25), (3.2, 2.35), (0.8, 2.2)], ["icing", "icing", "icing", "frost"], 20)
    for i in range(6):
        a = TAU * i / 6 + 0.26; m.strawberry(6.35 * cos(a), 6.35 * sin(a), 3.15, 0.55, rot=(180, 0, 0))
        b = a + TAU / 12; m.swirl(6.35 * cos(b), 6.35 * sin(b), 2.1, 0.72, layers=2, n=8, h=0.95)

# ── 등급 고리: 게임에서 등급 색으로 바뀐다 ─────────────────────────────
def nest_ring(m):
    m.lathe([(4.5, 0), (4.75, 0.3), (4.5, 0.62), (4.0, 0.7), (1.0, 0.7)], ["tint_dark", "tint", "tint_light", "tint"], 24)
    for i in range(12):
        a = TAU * i / 12; m.ball(4.42 * cos(a), 4.42 * sin(a), 0.62, 0.42, 0.42, 0.36, "icing" if i % 2 else "tint", 6, 4)

# ── 말랑이 상자: 컵케이크 선물 상자 (몸통과 뚜껑이 따로) ────────────────
def gift_box(m):
    N = 32
    rows = ((2.15, 0, 0.0), (2.3, 0.25, 0.03), (2.62, 3.0, 0.03), (2.7, 3.35, 0.0), (2.45, 3.4, 0.0), (2.35, 2.9, 0.0))
    m.stack([oval(r, r, z, N, 5, wave=wv, k=16) for r, z, wv in rows], lambda l, j: ("tint" if j % 2 else "tint_dark") if l < 2 else "icing")
    m.stack([oval(r, r, z, 16, 5) for r, z in ((2.5, 0.0), (2.52, 0.3), (2.3, 0.4))], "tint_dark")
    for a in range(4):  # 네 면의 하트
        m.plate(heart(0.92, 0, 1.75), -2.78, -2.3, "icing", move(rz=90 * a), 0.1)
        m.plate(heart(0.58, 0, 1.75), -2.9, -2.6, "tint", move(rz=90 * a), 0.08)
def gift_lid(m):  # 원점은 뚜껑 바닥
    m.stack([oval(r, r, z, 20, e) for r, z, e in ((2.75, 0, 5), (2.95, 0.12, 5), (2.95, 0.75, 5), (2.7, 1.0, 4.5), (1.6, 1.45, 3.5), (0.4, 1.6, 2.5))], ["tint_dark", "tint", "tint", "tint", "tint"])
    m.drip(1.75, 1.75, 1.32, 0.55, 8, 24, 3, "icing", 0.4, thick=0.2)
    for s in (-1, 1):  # 리본
        m.stack([[(s * x, y * k, z + zz * k) for y, zz in ((-0.5, 0), (-0.32, 0.42), (0.32, 0.42), (0.5, 0), (0.32, -0.42), (-0.32, -0.42))] for x, z, k in ((0.1, 2.35, 0.5), (0.75, 2.75, 1.15), (1.5, 2.95, 1.35), (1.95, 2.7, 0.7))], "tint")
    m.ball(0, 0, 2.55, 0.55, 0.55, 0.5, "tint_light", 8, 5)

# ── 사탕 가로등 높이 16 ───────────────────────────────────────────────
def lamp(m):
    m.lathe([(1.7, 0), (1.7, 0.7), (1.25, 1.0), (1.1, 1.7), (0.55, 2.1)], ["choco", "milk_choco", "choco", "milk_choco"], 12)
    m.candy(0, 0, 2.0, 10.6, 0.46, n=8, seg=10, turns=1.5)
    m.ball(0, 0, 5.9, 0.8, 0.8, 0.42, "frost", 10, 5)
    m.stack([oval(r, r, z, 20, wave=wv, k=10) for r, z, wv in ((0.5, 10.2, 0), (0.95, 10.4, 0.03), (1.55, 11.5, 0.05), (1.35, 11.55, 0.03))], lambda l, j: "pink" if (j // 1) % 2 else "frost")
    m.lathe([(1.2, 11.35), (1.75, 12.1), (1.95, 13.0), (1.75, 13.9), (1.2, 14.3)], "glow", 12)
    for i in range(4):  # 등을 감싼 크림색 살
        a = TAU * i / 4 + TAU / 8; m.tube([(r * cos(a), r * sin(a), z) for r, z in ((1.4, 11.4), (1.9, 12.2), (2.08, 13.0), (1.88, 13.9), (1.4, 14.35))], 0.13, "cream", 4)
    m.lathe([(1.75, 14.15), (2.0, 14.3), (1.75, 14.6), (1.1, 14.8)], "pink", 12)
    m.swirl(0, 0, 14.5, 1.35, layers=2, n=10, h=1.25); m.cherry(0, 0, 15.3, 0.42)

# ── 딸기 화분 5.4 x 8 ─────────────────────────────────────────────────
def planter(m):
    m.stack([oval(r, r, z, 20, wave=wv, k=10) for r, z, wv in ((1.75, 0, 0), (1.85, 0.2, 0.035), (2.45, 2.5, 0.035), (2.6, 2.75, 0.02), (2.3, 2.8, 0), (2.2, 2.3, 0))], lambda l, j: ("pink" if j % 2 else "icing") if l < 2 else "cream")
    m.lathe([(2.25, 2.1), (2.2, 2.5), (0.6, 2.7)], "choco", 10)
    for x, y, z, r, c in ((0, 0.2, 5.0, 2.15, "leaf"), (-1.35, -0.4, 4.0, 1.55, "leaf_dark"), (1.4, -0.2, 4.1, 1.5, "leaf_dark"), (0.1, -1.1, 3.8, 1.35, "leaf"), (0.3, 0.9, 6.2, 1.35, "leaf")):
        m.stack([oval(r * cos(math.pi * q), r * cos(math.pi * q), r * 0.88 * sin(math.pi * q) + z, 10, wave=0.08, k=5, turn=q * 1.5) for q in (-0.42, -0.22, 0.0, 0.22, 0.42)], c)
    for x, y, z in ((-1.4, -1.75, 3.6), (0.75, -2.2, 3.5), (1.9, -1.35, 4.5), (-0.55, -1.75, 4.8), (0.6, -1.55, 5.9), (0.4, 1.75, 4.9)):
        m.strawberry(x, y, z, 0.42)
    for x, y, z, a in ((-1.2, -1.45, 5.6, -25), (1.55, -1.3, 5.35, 30), (0.0, -2.25, 4.35, 0), (0.2, -0.4, 7.2, 0)):
        t = move(x, y, z, rx=-20, rz=a); m.plate(disc(0.5, 0, 0, 10, 0.25, 5), -0.12, 0.08, "white", t); m.ball(0, -0.14, 0, 0.17, 0.12, 0.17, "gold", 6, 4, t)

# ── 구역 입구 문 48 x 25, 길 위로 16 비움 ──────────────────────────────
def gate(m):
    for s in (-1, 1):
        x = s * 20.5
        m.stack([oval(r, r, z, 24, wave=wv, k=12) for r, z, wv in ((2.5, 0, 0), (2.6, 0.3, 0.035), (3.3, 3.6, 0.035), (3.1, 3.7, 0.02))], lambda l, j: "milk_choco" if j % 2 else "choco", move(x))
        m.drip(2.75, 2.75, 3.65, 1.0, 7, 21, color="icing", top=0.7, thick=0.55, at=move(x))
        m.candy(x, 0, 3.9, 19.4, 1.25, n=8, seg=10, turns=1.6)
        m.lathe([(1.4, 19.1), (2.1, 19.4), (2.3, 20.1), (1.7, 20.6)], "pink", 12, move(x)); m.swirl(x, 0, 20.4, 1.95, layers=3, n=12, h=3.0); m.cherry(x, 0, 23.0, 0.75)
    outer = [(-17.5, 16.2), (-18.2, 17.0), (-18.2, 21.0), (-17.0, 22.2), (-12, 23.0), (-6, 23.6), (0, 23.8), (6, 23.6), (12, 23.0), (17.0, 22.2), (18.2, 21.0), (18.2, 17.0), (17.5, 16.2)]
    m.plate(outer, -0.75, 0.75, "cookie", edge=0.3, rim="crust")
    inner = [(x * 0.94, 19.9 + (z - 19.9) * 0.76) for x, z in outer]
    m.plate(inner, -1.05, 1.05, "pink_deep", edge=0.12, rim="icing")  # 흰 글씨가 읽히는 바탕
    for s in (-1, 1): m.tube([(s * 17.6, 0, 18.2), (s * 20.4, 0, 17.4)], 0.42, "wafer", 6); m.tube([(s * 17.6, 0, 20.6), (s * 20.4, 0, 19.6)], 0.42, "wafer", 6)
    # 간판 위로 흘러내린 아이싱
    icing_strip(m, 17.6, lambda x: 23.85 - 1.65 * abs(x / 17.6) ** 2.2, 1.3)
    for x, c in ((-13, "cookie"), (13, "cookie")):  # 간판 끝의 쿠키 (앞뒤)
        for y0, y1 in ((-1.45, -0.9), (0.9, 1.45)):
            m.plate(disc(1.9, x, 17.4, 12, 0.03, 6), y0, y1, c, rim="crust")
            for dx, dz in ((-0.85, 0.35), (0.35, 0.95), (0.05, -0.35), (0.95, -0.5), (-0.55, -1.0)): m.ball(x + dx, y0 if y0 < 0 else y1, 17.4 + dz, 0.3, 0.16, 0.3, "choco", 6, 4)
    m.lathe([(1.7, 23.9), (1.95, 24.2), (1.7, 24.6)], "pink", 12); m.strawberry(0, 0, 27.2, 1.45, rot=(180, 0, 0))

# ── 로비 입구 간판: 눕힌 케이크 64 x 13, 기둥은 x ±30 ─────────────────────
# 글씨는 따로 만든 LobbySignText를 앞뒤에 붙인다. 글씨 자리(가로 ±26, 높이 22.5~29.5)는 비워 둔다. 앞뒤 모양이 같다.
def lobby_sign(m):
    X, Z0, Z1, R = 32.0, 19.5, 32.5, 3.0; m.smooth = 52
    def board(d, n=3):  # 모서리가 둥근 네모. d만큼 안쪽
        out = []
        for cx, cz, a0 in ((X - R, Z0 + R, -90), (X - R, Z1 - R, 0), (-X + R, Z1 - R, 90), (-X + R, Z0 + R, 180)):
            out += [(cx + (R - d) * cos(rad(a0 + 90 * i / n)), cz + (R - d) * sin(rad(a0 + 90 * i / n))) for i in range(n + 1)]
        return out
    m.plate(board(0), -0.9, 0.9, "crust"); m.plate(board(0.7), -1.1, 1.1, "cream")
    def side(profile, color, n, x, z, turn=0.0): m.stack([oval(r, r, h, n, turn=turn) for r, h in profile], color, move(x, 0, z, rx=90))  # 앞뒤로 누운 둥근 조각
    beads = [(-25.2 + 50.4 * i / 12, Z0 + 0.4) for i in range(13)] + [(s * (X - 0.4), z) for s in (-1, 1) for z in (25.2, 28.9)]
    for x, z in beads: side([(0.9, -1.95), (2.0, -1.2), (2.0, 1.2), (0.9, 1.95)], "frost", 8, x, z, math.pi / 8)  # 짜 올린 생크림 테두리
    # 위를 덮고 흘러내린 초콜릿
    N, H = 50, X - 1.0; xs = [-H + 2 * H * i / N for i in range(N + 1)]; edge = lambda x: max(0, abs(x) - 28.5) / 2.5
    low = lambda x: 31.7 - 1.7 * (0.5 + 0.5 * cos(x * 0.84)) ** 1.4 * (0.72 + 0.28 * sin(x * 0.45 + 0.6)) - 0.8 * edge(x)
    m.plate([(x, low(x)) for x in xs] + [(x, 33.1 - 1.5 * edge(x) ** 1.6) for x in (H, 30.2, 28.5, 0, -28.5, -30.2, -H)], -1.5, 1.5, "choco")
    for s in (-1, 1):  # 초콜릿 롤케이크 기둥: 쿠키 받침, 분홍 리본, 앞뒤의 단면
        x = s * 30.0
        m.lathe([(2.9, 0), (2.9, 0.8), (1.7, 1.0), (1.7, 9.4), (1.92, 9.5), (1.92, 10.7), (1.7, 10.8), (1.7, 20.0)], ["cookie", "cookie", "milk_choco", "pink", "pink", "pink", "milk_choco"], 12, move(x))
        side([(2.25, -2.0), (2.75, -1.75), (2.75, 1.75), (2.25, 2.0)], ["icing", "milk_choco", "icing"], 14, x, 21.2)
        for f in (-1, 1):
            for q in (-1, 1): m.stack([[(x + q * a, f * 1.95 - 0.28, 10.1 - h), (x + q * a, f * 1.95 + 0.28, 10.1 - h), (x + q * a, f * 1.95 + 0.28, 10.1 + h), (x + q * a, f * 1.95 - 0.28, 10.1 + h)] for a, h in ((0.2, 0.35), (1.75, 1.0))], "pink_deep")
            m.box(x, f * 2.0, 9.65, 0.8, 0.8, 0.9, "pink")
            m.tube([(x + (0.1 + 1.8 * i / 11) * cos(i * 1.05), f * 2.0, 21.2 + (0.1 + 1.8 * i / 11) * sin(i * 1.05)) for i in range(12)], 0.27, "milk_choco", 3)
    for i, x in enumerate((-27, -18, -9, 9, 18, 27)):  # 생크림 봉우리
        m.lathe([(1.75, 32.9), (2.1, 33.5), (1.25, 34.15), (1.4, 34.6), (0.7, 35.2)], "icing", 8, move(x))
        if i in (1, 4): m.lathe([(1.2, 34.75), (1.5, 35.15), (1.3, 35.5), (1.3, 35.8), (1.5, 36.15), (1.1, 36.6)], ["mint", "mint", "icing", "mint", "mint"], 8, move(x))  # 마카롱
        else: m.ball(x, 0, 35.7, 0.95, color="berry", n=8, m=5); m.tube([(x, 0, 36.5), (x + 0.3, 0, 37.3), (x + 0.9, 0, 37.9)], 0.13, "milk_choco", 3)
    m.lathe([(2.9, 32.9), (3.4, 33.5), (2.4, 34.4)], "icing", 14)  # 가운데: 크림 위의 말랑이
    m.ball(0, 0, 36.2, 2.8, 2.3, 2.2, "frost", 14, 8)
    for f in (-1, 1):
        for q in (-1, 1):
            for dx, z, r, y0, y1, c in ((0.95, 36.5, 0.36, 1.7, 2.2, "ink"), (1.7, 35.75, 0.42, 1.4, 1.95, "pink_deep")): m.plate(disc(r, q * dx, z, 7), *sorted((f * y0, f * y1)), c)
        m.tube([(-0.4, f * 2.24, 35.95), (0, f * 2.26, 35.72), (0.4, f * 2.24, 35.95)], 0.1, "ink", 3)

# ── 간판에 붙이는 입체 글씨. 외곽선은 outline_text.py가 만든 sign_text.json. 뒷면이 y 0, 앞으로 1.5 튀어나온다 ──
def letters(m, polys, y0, y1, color, bevel=0.0):
    """외곽선(구멍 포함)에 두께를 준다. bevel만큼 바깥으로 부풀려 앞 모서리를 둥글린다. y0이 뒤, y1이 앞(작은 값)."""
    from mathutils.geometry import tessellate_polygon
    def grow(ring, d):
        out, n = [], len(ring)
        for i in range(n):
            p, q, t = Vector(ring[i - 1]), Vector(ring[i]), Vector(ring[(i + 1) % n]); a, b = (q - p).normalized(), (t - q).normalized()
            k = Vector((a.y + b.y, -a.x - b.x)); k = k.normalized() if k.length > 1e-6 else Vector((a.y, -a.x))
            out.append(q + k * d / max(0.75, k.dot(Vector((a.y, -a.x)))))  # 뾰족한 모서리가 길게 튀지 않게 제한
        return out
    for poly in polys:
        steps = [(0.0, y1), (bevel, y1 + bevel), (bevel, y0)] if bevel else [(0.0, y1), (0.0, y0)]
        v = [[[m.bm.verts.new((p[0], y, p[1])) for p in grow(ring, d)] for ring in poly] for d, y in steps]
        for a, b in zip(v, v[1:]):
            for ra, rb in zip(a, b):
                n = len(ra)
                for j in range(n): m.face((ra[j], rb[j], rb[(j + 1) % n], ra[(j + 1) % n]), color)
        tri = tessellate_polygon([[Vector((x, z, 0)) for x, z in ring] for ring in poly])
        for cap, flip in ((v[0], False), (v[-1], True)):
            flat = [q for ring in cap for q in ring]
            for t in tri: m.face([flat[i] for i in (t[::-1] if flip else t)], color)
def sign_text(m):  # 모델 이름과 같은 이름의 글씨를 만든다
    import json; m.smooth = 50
    d = json.load(open(os.path.join(HERE, "sign_text.json"), encoding="utf-8"))[m.name]; lift = lambda ps: [[[(x, z + 0.45) for x, z in r] for r in p] for p in ps]
    letters(m, lift(d["back"]), 0.0, -0.7, "choco")
    for p, b in zip(lift(d["face"]), d.get("bevel") or [0.2] * len(d["face"])): letters(m, [p], -0.6, -1.5, "frost", b)

# ── 메뉴판 14.5 x 12.5 ────────────────────────────────────────────────
def menu_board(m):
    for s in (-1, 1):
        m.candy(s * 6.2, 0.5, 0.6, 12.0, 0.42, n=6, seg=7); m.lathe([(1.15, 0), (1.15, 0.5), (0.7, 0.9)], "choco", 8, move(s * 6.2, 0.5))
        m.tube([(s * 6.2, 0.5, 2.6), (s * 6.2, 2.0, 0.3)], 0.28, "wafer", 5)
    m.box(0, 0, 3.0, 14.0, 0.8, 9.0, "wafer", 0.35); m.box(0, -0.28, 3.7, 12.6, 0.7, 7.6, "choco", 0.2)
    icing_strip(m, 7.25, lambda x: 11.95, 0.72, 2.6, 1.0, 26)
    m.swirl(0, 0, 12.0, 1.0, layers=2, h=1.2); m.cherry(0, 0, 12.75, 0.42)
    m.box(0, -0.75, 2.75, 12.8, 1.3, 0.4, "cookie", 0.12)  # 아래 선반과 빵
    for x, a in ((-4.2, 8), (4.4, -6)):
        t = move(x, -0.85, 3.45, rz=a); m.stack([oval(0.42 * r, 0.36 * r, 0, 8) for r in (0.35, 0.85, 1, 1, 0.85, 0.35)] and [[(xx, y * r, z * r) for y, z, _ in oval(0.42, 0.36, 0, 8)] for xx, r in ((-1.7, 0.4), (-1.3, 0.85), (-0.5, 1), (0.5, 1), (1.3, 0.85), (1.7, 0.4))], "crust", t)
        for k in (-0.8, 0, 0.8): m.box(k, -0.02, 0.28, 0.16, 0.5, 0.12, "dough", at=t, rot=(0, 0, 25))
    m.plate(heart(0.75, 0, 4.0), -1.45, -1.0, "frost", edge=0.1)

# ── 몬스터 집 (앞이 트여 있고 가운데 바닥에 몬스터가 앉는다) ─────────────
def shell(m, outer, inner, y0, y1, out, inn, tilt=0.0):
    """앞이 뚫린 집 몸통: 바깥 외곽선과 안쪽 외곽선 사이를 채운 두꺼운 껍질 + 뒷벽. 두 외곽선의 점 개수가 같아야 한다."""
    assert len(outer) == len(inner); ring = outer + inner[::-1]; n = len(outer)
    m.stack([[(x, y, z) for x, z in ring] for y in (y0, y1)], lambda l, j: out if j < n - 1 else inn)
    m.plate(outer, y1 - 0.02, y1 + 0.7, out)
def slab(m, w, l, base="cookie", mat="pink"):
    m.stack([oval(w / 2 - d, l / 2 - d, z, 24, 7) for d, z in ((0.25, 0), (0, 0.25), (0, 0.7), (0.3, 0.95))], base)
    m.stack([oval(w / 2 - 2.4 - d, l / 2 - 2.2 - d, z, 20, 4) for d, z in ((0, 0.8), (0, 1.02), (0.35, 1.12))], mat)
def den_mole(m):  # 두더지: 식빵 굴
    slab(m, 18, 16, "crust_dark", "sack")
    o = arch(16.6, 10.4, 14, 2.7, 2.2); i = arch(12.6, 8.7, 14, 2.5, 2.0)
    o = [(x, z + 0.75) for x, z in o]; i = [(x, z + 0.75) for x, z in i]
    k = len(o); ring = lambda y, s: [(x * s, y, 0.75 + (z - 0.75) * s) for x, z in o] + [(x, y, z) for x, z in i[::-1]]
    m.stack([ring(-6.4, 0.94), ring(-5.7, 1.0), ring(5.4, 1.0)], lambda l, j: ("dough" if l == 0 else "crust") if j < k - 1 else "milk_choco")
    m.stack([[(x * s, y, 0.75 + (z - 0.75) * s) for x, z in o] for y, s in ((5.38, 1.0), (6.6, 0.95), (7.3, 0.8))], "crust")
    for y in (-3.4, 0, 3.4):  # 식빵 칼집
        pts = [(x, 0, z) for x, z in arch(12.4, 10.9, 8, 2.6, 0)[2:-2]]; m.tube([(x, y - 0.9 + 0.25 * x / 3, z + 0.32) for x, _, z in pts], [0.1] + [0.5] * (len(pts) - 2) + [0.1], "dough", 5)
    m.box(6.3, -6.9, 0.9, 2.2, 1.1, 2.2, "sack", 0.4); m.lathe([(0.45, 3.0), (0.7, 3.5)], "sack_fold", 8, move(6.3, -6.9))  # 밀가루 자루
    m.plate(disc(1.45, 0, 10.4, 14, 0.04, 7), -7.0, -6.2, "cookie", edge=0.12, rim="crust")  # 간판: 달 모양 (졸린 두더지)
    moon = [(0.75 * cos(a), 10.4 + 0.75 * sin(a)) for a in [rad(60 + 30 * q) for q in range(9)]] + [(0.32 + 0.6 * cos(a), 10.4 + 0.6 * sin(a)) for a in [rad(280 - 40 * q) for q in range(5)]]
    m.plate(moon, -7.18, -6.8, "gold")
def den_cat(m):  # 고양이: 귀 달린 딸기 크림 케이크 집
    slab(m, 18, 16, "cookie", "frost")
    N = 28; hole = lambda a: abs((a - 1.5 * math.pi + math.pi) % TAU - math.pi) < 0.66
    # 둥근 케이크 벽: 앞쪽만 비운 두꺼운 고리
    A = [rad(270 + 40 + 280 * i / 22) for i in range(23)]
    sec = [(7.7, 0.8), (7.7, 3.3), (7.95, 3.45), (7.95, 4.3), (7.7, 4.45), (7.7, 8.4), (6.3, 8.4), (6.3, 0.8)]
    cols = ["dough", "dough", "berry", "dough", "frost", "icing", "icing", "icing"]
    m.stack([[(r * cos(a), r * 0.93 * sin(a), z) for r, z in sec] for a in A], lambda l, j: ["dough", "icing", "icing", "icing", "dough", "icing", "frost", "icing"][j])
    m.lathe([(7.9, 8.1), (8.1, 8.4), (8.1, 8.9), (7.6, 9.3), (3.5, 10.3), (0.8, 10.6)], ["icing", "icing", "icing", "frost", "frost"], N, move(s=(1, 0.94, 1)))
    m.drip(7.55, 7.1, 9.0, 1.9, 11, 44, color="frost", top=1.5, thick=0.65)
    for s in (-1, 1):  # 고양이 귀
        m.plate([(s * 6.6, 8.6), (s * 5.9, 12.6), (s * 2.2, 10.0)] if s < 0 else [(2.2, 10.0), (5.9, 12.6), (6.6, 8.6)], -1.6, 0.2, "cat", edge=0.35)
        m.plate([(s * 5.75, 9.4), (s * 5.5, 11.6), (s * 3.4, 10.1)] if s < 0 else [(3.4, 10.1), (5.5, 11.6), (5.75, 9.4)], -1.8, -1.3, "frost")
        m.tube([(s * 5.0, -6.1, 0.9), (s * 5.0, -6.3, 4.5), (s * 4.9, -6.2, 8.4)], 0.55, "icing", 6); m.strawberry(s * 5.0, -6.3, 2.6 + 6.9, 0.7, rot=(180, 0, 0))
    m.swirl(0, 0, 10.3, 1.7, layers=3, n=12, h=2.4); m.strawberry(0, 0, 14.6, 1.05, rot=(180, 0, 0))
def den_dog(m):  # 경비견: 생강과자 초소
    slab(m, 18, 16, "crust_dark", "navy")
    o = [(-7.6, 0.8), (-7.6, 6.6), (0, 11.4), (7.6, 6.6), (7.6, 0.8)]; i = [(-5.7, 0.8), (-5.7, 6.4), (0, 9.4), (5.7, 6.4), (5.7, 0.8)]
    shell(m, o, i, -5.8, 5.6, "crust", "cookie")
    for s in (-1, 1):  # 아이싱 지붕
        q = [(0, 11.35), (s * 8.7, 5.9), (s * 8.9, 6.7), (0, 12.3)]; q = q if s > 0 else q[::-1]
        m.plate(q, -6.9, 7.0, "icing")
        for y in (-4.5, -1.5, 1.5, 4.5):  # 지붕 사탕
            for t in (0.32, 0.7): m.ball(s * 8.8 * t, y, 12.3 - 5.6 * t + 0.06, 0.62, 0.62, 0.34, ("pink", "mint", "gold", "frost")[int(abs(y) + t * 10) % 4], 8, 4, rot=(0, s * 32, 0))
        m.candy(s * 6.75, -6.1, 0.8, 6.9, 0.5, n=8, seg=6)
        for k in range(5): m.ball(s * (0.9 + 1.75 * k), -6.95, 11.4 - 1.1 * k, 0.62, 0.4, 0.62, "icing", 8, 5)  # 처마 크림
    m.plate(bone(1.25, 0, 10.0), -7.6, -6.75, "cream", edge=0.18)
    m.lathe([(0.9, 12.0), (1.0, 12.6), (0.7, 12.8)], "navy", 10); m.lathe([(0.62, 12.7), (0.72, 13.3), (0.45, 13.8)], "berry", 10)  # 경비등
    m.lathe([(1.25, 0.9), (1.5, 1.9), (1.3, 1.95), (1.15, 1.5)], "pink", 12, move(6.4, -7.0)); m.ball(6.4, -7.0, 1.75, 1.05, 1.05, 0.4, "milk_choco", 8, 4)  # 밥그릇

# ── 경비원 몬스터 (게임 크기 그대로, 눈은 게임에서 따로 붙인다) ────────────
EYES = {  # 이름: (x, 앞쪽 y, 높이 z, 폭, 높이)  Catalog.luau의 face와 같은 값
    "MonsterDog": (1.12, -2.5, 6.2, 0.62, 0.86), "MonsterMole": (0.98, -2.14, 4.98, 0.62, 0.7), "MonsterCat": (1.14, -2.36, 5.5, 0.6, 0.8)}
def body(m, rows, color, n=18, at=Matrix()):  # rows: (반지름 x, 반지름 y, 높이)
    m.stack([oval(a, b, z, n, 2.3) for a, b, z in rows], color, at)
def paw(m, x, y, z, r, c, toe, at=Matrix()):
    m.ball(x, y, z, r, r * 1.35, r * 0.72, c, 10, 5, at)
    for k in (-1, 0, 1): m.ball(x + k * r * 0.5, y - r * 1.12, z - r * 0.08, r * 0.27, r * 0.3, r * 0.34, toe, 6, 4, at)
def dog(m):
    for s in (-1, 1): paw(m, s * 1.25, -0.5, 0.62, 0.95, "dog", "dog_light")
    body(m, ((1.5, 1.4, 0.55), (2.35, 2.05, 1.3), (2.55, 2.2, 2.4), (2.25, 1.95, 3.6), (1.7, 1.5, 4.4)), "dog")
    # 경비 조끼: 남색 바탕에 크림 띠, 단추
    body(m, ((2.42, 2.1, 1.55), (2.68, 2.34, 2.0), (2.68, 2.34, 2.45), (2.62, 2.28, 2.75), (2.42, 2.12, 3.5), (1.95, 1.72, 4.25), (1.6, 1.4, 4.3)), ["navy_dark", "navy", "cream", "navy", "navy", "navy_dark"])
    m.plate([(-0.75, 4.15), (0.75, 4.15), (0, 2.9)], -2.42, -1.6, "dog_light"); m.plate([(-0.22, 4.05), (0.22, 4.05), (0.34, 3.2), (0, 2.8), (-0.34, 3.2)], -2.56, -2.2, "berry")
    for z in (1.85, 2.32): m.ball(0, -2.36, z, 0.17, 0.12, 0.17, "gold", 6, 4)
    m.plate(disc(0.42, 1.25, 3.2, 10, 0.12, 5), -2.24, -1.8, "gold")
    # 머리
    m.ball(0, -0.1, 6.0, 2.85, 2.55, 2.25, "dog", 18, 10)
    m.ball(0, -2.35, 5.25, 1.35, 1.15, 0.88, "dog_light", 14, 7); m.ball(0, -3.42, 5.72, 0.52, 0.34, 0.38, "dark", 8, 5)
    m.ball(0, -3.0, 4.62, 0.45, 0.5, 0.2, "tongue", 8, 4, rot=(18, 0, 0))
    m.ball(1.2, -1.72, 6.4, 1.02, 0.86, 1.08, "dog_dark", 10, 6)
    for s in (-1, 1):
        m.ball(s * 2.72, -0.15, 5.7, 0.55, 1.0, 1.75, "dog_dark", 10, 7, rot=(0, -s * 16, 0))
        m.ball(s * 1.14, -2.42, 7.12, 0.55, 0.22, 0.17, "dog_dark", 8, 4, rot=(0, s * 20, 0))  # 눈썹
        m.ball(s * 1.75, -2.02, 5.3, 0.45, 0.3, 0.27, "frost", 8, 4)
    # 경비 모자
    t = move(0, -0.15, 7.35, rx=-4)
    m.stack([oval(a, b, z, 18, 2.1) for a, b, z in ((2.0, 1.85, 0), (2.02, 1.87, 0.62), (2.6, 2.45, 1.05), (2.5, 2.35, 1.45), (0.5, 0.5, 1.75))], ["navy_dark", "navy", "navy", "navy"], t)
    m.stack([oval(2.0 * k, 1.35 * k, z, 14, 2.2, cy=-1.45) for k, z in ((0.92, 0.02), (1.0, 0.12), (0.92, 0.26))], "navy_dark", t)
    m.stack([oval(2.08, 1.93, z, 18, 2.1) for z in (0.36, 0.56)], "gold", t)
    m.plate(disc(0.55, 0, 0.98, 10, 0.12, 5), -2.62, -2.0, "gold", t, 0.08)
    # 팔: 오른손에 바게트 봉
    m.ball(-2.55, -0.75, 3.1, 0.72, 0.85, 1.3, "navy", 10, 6, rot=(-28, 14, 0)); m.ball(-2.75, -1.65, 2.35, 0.68, 0.7, 0.62, "dog_light", 10, 5)
    m.ball(2.55, -0.9, 3.25, 0.72, 0.85, 1.25, "navy", 10, 6, rot=(-50, -14, 0)); m.ball(2.8, -2.0, 3.0, 0.7, 0.7, 0.66, "dog_light", 10, 5)
    b = move(2.85, -2.35, 1.6, rx=14, ry=8)
    m.lathe([(0.2, 0), (0.46, 0.4), (0.55, 1.4), (0.55, 4.0), (0.46, 4.9), (0.18, 5.3)], "crust", 8, b)
    for z in (2.6, 3.4, 4.2): m.box(0, -0.42, z, 0.75, 0.3, 0.2, "dough", at=b, rot=(0, 28, 0))
    m.tube([(0, 2.0, 1.6), (0, 2.9, 2.0), (0, 3.3, 2.9), (0, 2.9, 3.7), (0, 2.3, 3.6)], [0.4, 0.46, 0.46, 0.4, 0.2], "dog_dark", 7)
def mole(m):
    for s in (-1, 1): paw(m, s * 1.2, -0.75, 0.5, 0.82, "mole_skin", "white")
    body(m, ((1.9, 1.7, 0.4), (2.85, 2.4, 1.1), (3.1, 2.6, 2.4), (2.95, 2.5, 3.8), (2.6, 2.3, 5.1), (1.8, 1.65, 6.1), (0.5, 0.5, 6.5)), "mole")
    # 밀가루 포대 앞치마
    body(m, ((2.75, 2.35, 0.95), (3.2, 2.7, 1.5), (3.24, 2.74, 2.4), (3.12, 2.64, 3.3), (2.95, 2.45, 3.35)), ["sack_fold", "sack", "sack", "sack_fold"])
    m.plate(heart(0.72, 0, 2.3), -2.98, -2.5, "pink", edge=0.08)
    for s in (-1, 1):
        # 큰 앞발과 발톱
        m.ball(s * 3.1, -1.15, 2.85, 0.78, 1.1, 0.95, "mole", 10, 6); t = move(s * 3.05, -2.35, 2.55, rz=s * 8)
        m.ball(0, 0, 0, 0.92, 0.6, 0.82, "mole_skin", 10, 6, t)
        for k in (-1, 0, 1): m.lathe([(0.24, 0), (0.17, 0.5), (0.05, 0.85)], "white", 6, t @ move(k * 0.5, -0.45, -0.1, rx=100))
        m.ball(s * 2.15, 0.1, 5.75, 0.62, 0.35, 0.66, "mole_dark", 8, 5); m.ball(s * 2.15, -0.2, 5.75, 0.38, 0.2, 0.42, "mole_skin", 8, 4)
        m.ball(s * 1.65, -2.12, 4.25, 0.45, 0.26, 0.27, "frost", 8, 4)
        m.ball(s * 1.0, -1.98, 5.5, 0.52, 0.24, 0.16, "mole_dark", 8, 4, rot=(0, -s * 12, 0))
    m.ball(0, -2.55, 4.2, 0.98, 0.95, 0.66, "mole_skin", 12, 6); m.ball(0, -3.45, 4.5, 0.42, 0.34, 0.34, "tongue", 8, 5)
    for s in (-1, 1): m.box(s * 0.2, -3.0, 3.3, 0.34, 0.16, 0.46, "white")
    # 잠옷 모자 겸 제빵 모자
    t = move(0, 0.1, 5.95, rx=-6)
    m.stack([oval(r, r, z, 16) for r, z in ((1.75, 0), (1.95, 0.2), (1.95, 0.6), (1.7, 0.75))], "icing", t)
    m.stack([oval(r, r, z, 14, cx=cx, cy=cy) for r, z, cx, cy in ((1.7, 0.6, 0, 0), (1.5, 1.5, 0.15, 0.1), (1.05, 2.4, 0.8, 0.2), (0.7, 2.75, 1.7, 0.2), (0.42, 2.35, 2.5, 0.1), (0.2, 1.7, 2.85, 0))], ["frost", "icing", "frost", "icing", "frost"], t)
    m.ball(2.9, 0, 1.4, 0.48, color="icing", n=8, m=5, at=t)
    m.lathe([(0.62, 0), (0.4, 0.5), (0.15, 0.8)], "mole_dark", 8, move(0, 2.4, 1.6, rx=-70))
def cat(m):
    for s in (-1, 1): paw(m, s * 1.0, -0.65, 0.48, 0.75, "cat_light", "frost")
    body(m, ((1.3, 1.3, 0.45), (1.95, 1.75, 1.1), (2.05, 1.85, 2.1), (1.7, 1.55, 3.2), (1.25, 1.2, 3.9)), ["cat", "icing", "pink", "icing"])
    body(m, ((1.72, 1.55, 1.38), (2.16, 1.96, 1.5), (2.16, 1.96, 1.85), (1.95, 1.75, 1.95)), "mask")  # 허리띠
    m.plate(disc(0.4, 0, 1.68, 8), -2.16, -1.7, "gold")
    m.tube([(1.35 * cos(a), 1.3 * sin(a) - 0.05, 3.72) for a in [TAU * k / 12 for k in range(12)]] , 0.3, "berry", 5)
    m.tube([(1.35, -0.05, 3.72), (1.17, -0.7, 3.72)], 0.3, "berry", 5); m.ball(0, -1.62, 3.4, 0.36, 0.3, 0.36, "gold", 8, 5)
    # 머리와 귀
    m.ball(0, 0, 5.35, 2.65, 2.25, 1.95, "cat", 18, 10)
    for s in (-1, 1):
        t = move(s * 1.65, 0.05, 6.55, ry=s * 20)
        m.stack([[(x * k, y * k, z) for x, y in ((-0.95, -0.4), (0.95, -0.4), (0.95, 0.4), (-0.95, 0.4))] for k, z in ((1.0, 0), (0.72, 0.85), (0.12, 1.85))], "cat_dark", t)
        m.plate([(-0.5, 0.35), (0.5, 0.35), (0, 1.35)], -0.52, -0.1, "frost", t)
        m.ball(s * 1.95, -1.62, 4.72, 0.42, 0.26, 0.26, "frost", 8, 4)
        for k in (0, 1): m.tube([(s * 1.55, -1.95, 4.75 - 0.32 * k), (s * 3.35, -1.95, 4.95 - 0.55 * k)], [0.07, 0.035], "white", 4)
        m.ball(s * 0.42, -2.2, 4.62, 0.55, 0.36, 0.4, "cat_light", 8, 5)
        m.ball(s * 1.95, -0.75, 2.75, 0.5, 0.6, 1.0, "icing", 8, 6, rot=(-40, s * -14, 0)); m.ball(s * 1.85, -1.6, 2.35, 0.52, 0.52, 0.5, "cat_light", 8, 5)
    m.ball(0, -2.55, 4.92, 0.24, 0.18, 0.18, "tongue", 6, 4)
    # 도둑 복면과 흰자
    for s in (-1, 1): m.ball(s * 1.12, -1.62, 5.5, 1.06, 0.72, 0.72, "mask", 12, 6, rot=(0, -s * 10, s * 22)); m.ball(s * 1.12, -2.2, 5.5, 0.56, 0.22, 0.58, "white", 10, 5, rot=(0, 0, s * 14))
    # 생크림 모자와 딸기
    m.stack([oval(r, r, z, 16, wave=0.05, k=8) for r, z in ((1.25, 6.85), (1.6, 7.05), (1.45, 7.45))], "icing"); m.swirl(0, 0, 7.2, 1.25, layers=2, n=10, h=1.35); m.strawberry(0, 0, 9.35, 0.62, rot=(180, 0, 0))
    m.tube([(0, 1.6, 1.3), (0.4, 2.7, 1.5), (0.9, 3.4, 2.5), (0.7, 3.3, 3.8), (0.0, 3.0, 4.6)], [0.36, 0.42, 0.42, 0.38, 0.15], ["cat", "cat_dark", "cat", "cat_dark"], 7)
    m.stack([oval(r, r, z, 16, wave=wv, k=8) for r, z, wv in ((0.62, 0, 0), (0.66, 0.1, 0.05), (0.9, 0.95, 0.05), (0.85, 1.0, 0))], lambda l, j: "pink" if j % 2 else "frost", move(1.9, -2.35, 2.2)); m.swirl(1.9, -2.35, 3.15, 0.85, layers=2, n=8, h=1.05); m.cherry(1.9, -2.35, 3.95, 0.28)  # 훔친 컵케이크

def add_eyes(ob, collection=None):
    """화면 확인용 눈. 게임에서는 Looks.luau가 같은 자리에 붙인다(화나면 빨개지고 자면 감는다)."""
    x, y, z, w, h = EYES[ob.name]; m = Model(ob.name + "_Eyes")
    for s in (-1, 1):
        m.ball(s * x, y, z, w / 2, 0.2, h / 2, "ink", 12, 7); m.ball(s * x - w * 0.14, y - 0.16, z + h * 0.18, w * 0.17, 0.08, h * 0.15, "white", 8, 4)
    e = m.finish((0, 0, 0), collection); e.parent = ob; return e

BUILD = {"BakeryAwning": awning, "BakeryNest": nest, "NestRing": nest_ring, "MallangiBox": gift_box, "MallangiLid": gift_lid, "CandyLamp": lamp,
         "BerryPlanter": planter, "BakeryGate": gate, "MenuBoard": menu_board, "LobbySign": lobby_sign, "LobbySignText": sign_text, "World1SignText": sign_text, "DenMole": den_mole, "DenCat": den_cat, "DenDog": den_dog,
         "MonsterDog": dog, "MonsterMole": mole, "MonsterCat": cat}

def build(name, location=(0, 0, 0), collection=None):
    m = Model(name); BUILD[name](m); return m.finish(location, collection)

if "--" in sys.argv and "save" in sys.argv[sys.argv.index("--"):]:
    only = sys.argv[sys.argv.index("save") + 1:] or list(BUILD)
    for name in only:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        ob = build(name); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, name + ".blend"), compress=True)
        bpy.ops.export_scene.fbx(filepath=os.path.join(HERE, name + ".fbx"), use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False)
        blend1 = os.path.join(HERE, name + ".blend1")
        if os.path.exists(blend1): os.remove(blend1)
