# 1구역·로비 오븐: 크림 지붕을 얹은 분홍 벽돌 화덕 (가로 15 x 높이 21.5 x 깊이 13 스터드, 입구가 앞 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 오븐만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
import bpy, bmesh, math
from mathutils import Matrix, Vector

NAME = "BakeryOven"
LOCATION = globals().get("OVEN_LOCATION", (0, 0, 0))

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

COLORS = [("wall", 222, 186, 194), ("brick", 206, 160, 174), ("brick_light", 234, 206, 210), ("choco", 80, 57, 50),
          ("milk_choco", 142, 100, 78), ("cream", 246, 236, 222), ("stone", 230, 210, 190), ("icing", 250, 241, 230),
          ("dark", 74, 54, 50), ("wood", 176, 136, 100), ("crust", 206, 156, 100), ("crust_dark", 180, 128, 80),
          ("dough", 230, 202, 150), ("flame", 240, 174, 118), ("flame_light", 250, 224, 160), ("cherry", 196, 84, 96)]
INDEX = {c[0]: i for i, c in enumerate(COLORS)}
CELL, GRID = 16, 4
img = bpy.data.images.get(NAME + "_Palette") or bpy.data.images.new(NAME + "_Palette", CELL * GRID, CELL * GRID)
px = [1.0] * (CELL * GRID) ** 2 * 4
for y in range(CELL * GRID):
    for x in range(CELL * GRID):
        c = COLORS[(y // CELL) * GRID + x // CELL]; k = (y * CELL * GRID + x) * 4
        px[k:k + 3] = [v / 255 for v in c[1:]]
img.pixels = px; img.pack()

bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
def face(verts, color):
    f = bm.faces.new(verts); i = INDEX[color]
    for loop in f.loops: loop[uv].uv = ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)
def stack(rings, colors, at=Matrix(), edge=None):
    """점 개수가 같은 고리들을 잇고 양 끝을 막는다. colors는 이름 하나 또는 층마다 하나씩, edge(변 번호)는 변마다 색을 바꿀 때."""
    if isinstance(colors, str): colors = [colors] * (len(rings) - 1)
    rings = [[bm.verts.new(at @ Vector(p)) for p in ring] for ring in rings]; n = len(rings[0])
    for a, b, c in zip(rings, rings[1:], colors):
        for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), edge(j) if edge else c)
    face(rings[0][::-1], colors[0]); face(rings[-1], colors[-1])
def box(x0, x1, y0, y1, z0, z1, color, at=Matrix()):
    stack([[(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)] for z in (z0, z1)], color, at)
def circle(r, z, seg, cx=0, cy=0): return [(cx + r * math.cos(math.tau * i / seg), cy + r * math.sin(math.tau * i / seg), z) for i in range(seg)]
def arch(half, bottom, spring, seg=8):
    return [(half, bottom)] + [(half * math.cos(math.pi * i / seg), spring + half * math.sin(math.pi * i / seg)) for i in range(seg + 1)] + [(-half, bottom)]

# ── 1. 받침과 벽돌 몸통 (앞부분은 아치 모양으로 파임) ──
box(-7.2, 7.2, -3.2, 6.5, 0, 1.6, "choco")
FRONT, INNER, BACK = -2.7, 1.2, 5.9
hole = arch(3.0, 1.5, 5.3)
outline = [(6.6, 1.5), (6.6, 10), (-6.6, 10), (-6.6, 1.5)] + hole[::-1]
stack([[(x, y, z) for x, z in outline] for y in (FRONT, INNER)], "wall", edge=lambda j: "dark" if 4 <= j < len(outline) - 1 else "wall")
box(-6.6, 6.6, INNER - 0.1, BACK, 1.5, 10, "wall")
stack([[(x, y, z) for x, z in arch(3.2, 1.6, 5.3)] for y in (INNER - 0.35, INNER)], "dark")
box(-3.1, 3.1, FRONT + 0.05, INNER, 1.5, 2.5, "milk_choco")

# 도드라진 벽돌 몇 장만
for x, z, c in ((-5.4, 8.9, "brick"), (5.3, 8.4, "brick_light"), (-5.5, 6.0, "brick_light"), (5.5, 5.3, "brick"), (-5.3, 4.4, "brick"), (4.9, 9.4, "brick")):
    box(x - 0.95, x + 0.95, FRONT - 0.16, FRONT + 0.3, z - 0.42, z + 0.42, c)
for s in (-1, 1):
    for y, z, c in ((-0.6, 8.6, "brick"), (3.6, 7.4, "brick_light"), (1.2, 5.2, "brick"), (4.2, 3.4, "brick"), (-1.0, 3.2, "brick_light")):
        a, b = sorted((s * 6.3, s * 6.76)); box(a, b, y - 0.95, y + 0.95, z - 0.42, z + 0.42, c)

# ── 2. 입구 둘레 돌: 두 색이 번갈아 ──
path = list(zip(arch(2.9, 2.4, 5.3), arch(4.0, 2.4, 5.3)))
stack([[(i[0], -2.5, i[1]), (i[0], -3.2, i[1]), (o[0], -3.2, o[1]), (o[0], -2.5, o[1])] for i, o in path],
      ["cream" if k % 2 == 0 else "stone" for k in range(len(path) - 1)])

# ── 3. 장작과 불꽃 (Neon 없이 차분한 살구색) ──
for x, y, z, turn in ((-0.2, -0.9, 2.85, 12), (0.3, 0.0, 2.85, -14), (0, -0.45, 3.4, 4)):
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z") @ Matrix.Rotation(math.pi / 2, 4, "Y")
    stack([circle(0.42, h, 6) for h in (-1.9, 1.9)], "wood", M)
def flame(x, y, z, w, h, color, lean):
    stack([[(x + lean * t * t + r * w * math.cos(a), y + r * w * 0.5 * math.sin(a), z + t * h) for a in (math.tau * i / 6 for i in range(6))]
           for t, r in ((0, 0.55), (0.28, 1.0), (0.62, 0.62), (1, 0.06))], color)
flame(-1.35, 0.1, 3.2, 0.75, 2.2, "flame", -0.25); flame(0.1, 0.2, 3.2, 1.05, 3.9, "flame", 0.3); flame(1.4, 0.1, 3.2, 0.7, 2.6, "flame", 0.2)
flame(0.0, -0.45, 3.3, 0.6, 2.3, "flame_light", 0.2); flame(-1.0, -0.4, 3.3, 0.36, 1.3, "flame_light", -0.1)

# ── 4. 앞 선반과 갓 구운 빵 ──
box(-7.5, 7.5, -6.5, -2.6, 1.7, 2.45, "wood")
for s in (-1, 1): box(s * 6.2 - 0.5, s * 6.2 + 0.5, -6.0, -3.0, 0, 1.8, "choco")
for x, turn in ((-4.7, 8), (0.0, -5), (4.7, 10)):
    M = Matrix.Translation((x, -4.75, 2.4)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
    e = lambda f, z: [(1.75 * f * math.cos(t), 1.1 * f * math.sin(t), z) for t in (math.tau * i / 8 for i in range(8))]
    stack([e(0.85, 0), e(1, 0.45), e(0.85, 1.1), e(0.5, 1.4)], ["crust", "crust", "crust_dark"], M)
    for dx in (-0.4, 0.4): box(dx - 0.13, dx + 0.13, -0.42, 0.42, 1.2, 1.48, "dough", M)

# ── 5. 둥근 지붕과 흘러내린 아이싱 ──
CY = 1.6
DOME = [(9.9, 0.97, 10), (10.2, 1.0, 10), (10.8, 1.0, 9), (11.9, 0.91, 5), (13.0, 0.68, 3.5), (13.7, 0.4, 2.6), (14.0, 0.14, 2.2)]  # 높이, 크기, 네모난 정도
def dome(a, z, out=0.0):
    z0 = max(DOME[0][0], min(z, DOME[-1][0]))
    lo, hi = next((p, q) for p, q in zip(DOME, DOME[1:]) if z0 <= q[0]); t = (z0 - lo[0]) / (hi[0] - lo[0])
    f, e = lo[1] + (hi[1] - lo[1]) * t, lo[2] + (hi[2] - lo[2]) * t
    r = f * (abs(math.cos(a) / 7.2) ** e + abs(math.sin(a) / 4.65) ** e) ** (-1 / e) + out
    return (r * math.cos(a), CY + r * math.sin(a), z)
q = [0, 12, 24, 33, 45, 65]
angles = [math.radians(v) for v in q + [90] + [180 - v for v in q[:0:-1]] + [180 + v for v in q] + [270] + [360 - v for v in q[:0:-1]]]
stack([[dome(a, z, out) for a in angles] for z, out in ((9.9, 0), (10.2, 0), (10.8, 0), (11.7, -0.15), (12.0, -1.0))], "brick")
LENGTHS = (0.8, 1.1, 0.7, 1.0, 0.75, 1.1, 0.8)  # 앞(270도) 쪽에도 방울이 오도록 일곱 개
STEP = math.tau / 7
def drip(a):
    u = (a % STEP) / STEP * 2 - 1
    return LENGTHS[int(a / STEP) % 7] * max(0, 1 - abs(u) ** 2.4) ** 0.8
samples = [STEP * (k + 0.5 + 0.5 * u) for k in range(7) for u in (-1, -0.76, -0.36, 0.36, 0.76)]
corners = [math.radians(v) for v in (27, 33, 39, 141, 147, 153, 207, 213, 219, 321, 327, 333)]  # 네모난 모서리를 따라가게
edge = [(a, drip(a)) for a in sorted([s for s in samples if all(abs(s - c) > 0.05 for c in corners)] + corners)]
ice = lambda z, out, follow: [dome(a, z - (d if follow else 0), out) for a, d in edge]
stack([ice(12.2, -0.4, False), ice(11.9, 0.0, True), ice(12.15, 0.27, True), ice(12.6, 0.3, False), ice(13.3, 0.3, False),
       ice(13.9, 0.25, False), ice(14.2, 0.0, False)], "icing")

# ── 6. 굴뚝, 크림, 체리 ──
HX, HY = 3.4, 3.2
box(HX - 1.6, HX + 1.6, HY - 1.6, HY + 1.6, 10.5, 18.6, "milk_choco")
box(HX - 1.72, HX + 1.72, HY - 1.72, HY + 1.72, 15.2, 15.8, "choco")
box(HX - 2.0, HX + 2.0, HY - 2.0, HY + 2.0, 18.4, 19.3, "choco")
stack([circle(r, z, 10, HX, HY) for z, r in ((19.2, 1.75), (19.55, 1.9), (20.05, 1.35), (20.5, 0.6))], "icing")
stack([circle(0.6 * math.sin(p), 20.9 - 0.6 * math.cos(p) / math.cos(0.3), 7, HX, HY) for p in (0.3 + (math.pi - 0.6) * k / 4 for k in range(5))], "cherry")

# ── 7. 마무리: 메시 하나 + 재질 하나 ──
bm.normal_update()  # 면 방향을 먼저 계산해야 오목한 면이 제대로 쪼개진다
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
me = bpy.data.meshes.new(NAME); bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = True
if hasattr(me, "set_sharp_from_angle"): me.set_sharp_from_angle(angle=math.radians(38))
ob = bpy.data.objects.new(NAME, me); bpy.context.scene.collection.objects.link(ob); ob.location = LOCATION
mat = bpy.data.materials.get(NAME + "_Mat")
if not mat:
    mat = bpy.data.materials.new(NAME + "_Mat"); mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bsdf.inputs["Roughness"].default_value = 0.85
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
    mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
me.materials.append(mat)
print(f"완성: 삼각형 {len(me.polygons)}개, 꼭짓점 {len(me.vertices)}개, 크기 {tuple(round(v, 3) for v in ob.dimensions)}")
