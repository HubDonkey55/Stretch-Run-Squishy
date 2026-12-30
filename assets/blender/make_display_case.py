# 1구역·로비 빵 진열장: 앞이 트인 쇼케이스 (가로 19 x 높이 9.8 x 깊이 8 스터드, 앞면은 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 진열장만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
import bpy, bmesh, math
from mathutils import Matrix, Vector

NAME = "DisplayCase"
LOCATION = globals().get("CASE_LOCATION", (0, 0, 0))

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

COLORS = [("cream", 246, 236, 222), ("pink", 218, 160, 178), ("wall", 222, 186, 194), ("choco", 80, 57, 50),
          ("icing", 250, 241, 230), ("crust", 206, 156, 100), ("crust_dark", 180, 128, 80), ("dough", 226, 190, 138),
          ("frost", 228, 165, 185), ("milk_choco", 142, 100, 78), ("berry", 196, 84, 96), ("sponge", 230, 202, 150),
          ("mint", 168, 208, 188)]
INDEX = {c[0]: i for i, c in enumerate(COLORS)}
CELL, GRID = 16, 4
img = bpy.data.images.get(NAME + "_Palette") or bpy.data.images.new(NAME + "_Palette", CELL * GRID, CELL * GRID)
px = [1.0] * (CELL * GRID) ** 2 * 4
for y in range(CELL * GRID):
    for x in range(CELL * GRID):
        i = (y // CELL) * GRID + x // CELL
        if i < len(COLORS):
            k = (y * CELL * GRID + x) * 4; px[k:k + 3] = [v / 255 for v in COLORS[i][1:]]
img.pixels = px; img.pack()

bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
def face(verts, color):
    f = bm.faces.new(verts); i = INDEX[color]
    for loop in f.loops: loop[uv].uv = ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)
def stack(rings, colors, at=Matrix()):
    """점 개수가 같은 고리들을 잇고 양 끝을 막는다. colors는 이름 하나 또는 층마다 하나씩."""
    if isinstance(colors, str): colors = [colors] * (len(rings) - 1)
    rings = [[bm.verts.new(at @ Vector(p)) for p in ring] for ring in rings]; n = len(rings[0])
    for a, b, c in zip(rings, rings[1:], colors):
        for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), c)
    face(rings[0][::-1], colors[0]); face(rings[-1], colors[-1])
def box(x0, x1, y0, y1, z0, z1, color):
    stack([[(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)] for z in (z0, z1)], color)
def circle(r, z, seg): return [(r * math.cos(math.tau * i / seg), r * math.sin(math.tau * i / seg), z) for i in range(seg)]

# ── 1. 아래 장: 초콜릿 굽 + 크림색 몸통 + 분홍 나무판 + 상판 ──
box(-8.8, 8.8, -3.4, 3.4, 0, 0.75, "choco")
box(-9.1, 9.1, -3.6, 3.6, 0.6, 4.5, "cream")
for k in range(7):
    cx = -7.8 + 2.6 * k
    box(cx - 1.05, cx + 1.05, -3.85, -3.4, 0.95, 4.1, "pink" if k % 2 == 0 else "wall")
def plate(hx, hy, z): return [(-hx, -hy, z), (hx, -hy, z), (hx, hy, z), (-hx, hy, z)]
stack([plate(9.3, 3.8, 4.4), plate(9.5, 4.0, 4.55), plate(9.5, 4.0, 4.85), plate(9.35, 3.85, 5.0)], "cream")

# ── 2. 진열칸: 뒤판, 비스듬한 옆판, 가운데 선반, 지붕판 ──
box(-8.7, 8.7, 2.9, 3.3, 4.9, 9.3, "wall")
for s in (-1, 1):
    stack([[(x, y, z) for y, z in ((-3.2, 4.9), (3.4, 4.9), (3.4, 9.25), (-1.9, 9.25), (-3.2, 7.3))] for x in (s * 8.5, s * 9.0)], "cream")
box(-8.6, 8.6, -1.9, 3.0, 6.95, 7.2, "cream")
box(-9.2, 9.2, -2.2, 3.6, 9.1, 9.5, "pink")

# ── 3. 지붕 위 크림 아이싱: 앞으로 살짝 흘러내림 ──
DRIPS = [(-7.6, 1.5, 0.35), (-4.5, 1.6, 0.6), (-1.4, 1.5, 0.35), (1.7, 1.6, 0.55), (4.8, 1.5, 0.3), (7.7, 1.4, 0.55)]
def icing(x):
    d = next((l * (1 - (abs(x - c) / w) ** 2.4) ** 0.8 for c, w, l in DRIPS if abs(x - c) < w), 0); b = 9.4 - d
    return [(x, 3.5, 9.4), (x, -2.1, 9.45), (x, -2.25, b), (x, -2.55, b + 0.12), (x, -2.5, 9.65), (x, -2.2, 9.8), (x, 3.5, 9.8)]
xs = {-9.3, 9.3} | {round(c + w * u, 4) for c, w, _ in DRIPS for u in (-1, -0.76, -0.36, 0.36, 0.76, 1)}
stack([icing(x) for x in sorted(xs)], "icing")

# ── 4. 빵: at은 바닥 가운데 자리 ──
def berry(at): stack([circle(0.2, 0, 6), circle(0.3, 0.18, 6), circle(0.08, 0.5, 6)], "berry", at)
def croissant(at):
    rings = []
    for k in range(8):  # 가운데가 통통하고 양 끝이 앞을 보는 초승달
        a = math.radians(-112 + 224 * k / 7); r = (0.12, 0.34, 0.5, 0.62, 0.62, 0.5, 0.34, 0.12)[k]
        c = Vector((1.0 * math.sin(a), 0.95 * math.cos(a) - 0.25, 0.5 + 0.12 * math.cos(a))); d = Vector((math.cos(a), -math.sin(a), 0))
        rings.append([c + Vector((-d.y, d.x, 0)) * r * math.cos(t) + Vector((0, 0, 1)) * r * 0.9 * math.sin(t) for t in (math.tau * i / 6 for i in range(6))])
    stack(rings, ["crust", "crust_dark", "crust", "crust_dark", "crust", "crust_dark", "crust"], at)
def donut(at, top):  # 살짝 세워 앞에서 구멍이 보임
    M = at @ Matrix.Translation((0, 0.1, 0.86)) @ Matrix.Rotation(math.radians(52), 4, "X"); N, K = 10, 5
    v = [[bm.verts.new(M @ Vector(((0.68 + 0.38 * math.cos(b)) * math.cos(a), (0.68 + 0.38 * math.cos(b)) * math.sin(a), 0.36 * math.sin(b))))
          for b in (math.tau * (j + 0.3) / K for j in range(K))] for a in (math.tau * i / N for i in range(N))]
    for i in range(N):
        for j in range(K): face((v[i][j], v[(i + 1) % N][j], v[(i + 1) % N][(j + 1) % K], v[i][(j + 1) % K]), top if j in (0, 1) else "dough")
def cupcake(at, cup, top):
    stack([circle(0.55, 0, 8), circle(0.78, 0.7, 8), circle(0.92, 0.85, 8), circle(0.62, 1.15, 8), circle(0.25, 1.4, 8)], [cup, top, top, top], at)
    berry(at @ Matrix.Translation((0, 0, 1.28)))
def slice_(at, sponge, top):  # 뾰족한 쪽이 앞
    tri = lambda s, z: [(0, -1.3 * s, z), (0.85 * s, 0.9 * s, z), (-0.85 * s, 0.9 * s, z)]
    stack([tri(1, z) for z in (0, 0.45, 0.6, 1.05, 1.25)], [sponge, "icing", sponge, top], at)
    berry(at @ Matrix.Translation((0, 0.35, 1.2)))
def loaf(at):
    e = lambda f, z: [(1.25 * f * math.cos(t), 0.75 * f * math.sin(t), z) for t in (math.tau * i / 8 for i in range(8))]
    stack([e(0.85, 0), e(1, 0.35), e(0.85, 0.85), e(0.4, 1.1)], ["crust", "crust", "crust_dark"], at)

P = lambda x, y, z, turn=0: Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
LOW, HIGH = 4.97, 7.17  # 상판과 선반에 살짝 파묻음
croissant(P(-6.6, -1.5, LOW, 8)); donut(P(-3.3, -1.5, LOW), "frost"); cupcake(P(0, -1.6, LOW), "milk_choco", "icing")
slice_(P(3.3, -1.4, LOW, 22), "sponge", "frost"); loaf(P(6.6, -1.4, LOW, -10))
cupcake(P(-6.6, -0.6, HIGH), "pink", "mint"); slice_(P(-3.3, -0.4, HIGH, -20), "milk_choco", "icing"); croissant(P(0, -0.5, HIGH, -6))
donut(P(3.3, -0.6, HIGH), "milk_choco"); cupcake(P(6.6, -0.6, HIGH), "choco", "frost")

# ── 5. 마무리: 메시 하나 + 재질 하나 ──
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
