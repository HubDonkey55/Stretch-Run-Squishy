# 1구역 베이커리 벽 한 칸 (42 x 34 x 6 스터드, 앞면은 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 벽만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
import bpy, bmesh, math
from mathutils import Matrix, Vector

NAME = "BakeryWall"
LOCATION = globals().get("WALL_LOCATION", (0, 0, 0))
W, H = 21.0, 34.0  # 폭의 절반, 높이

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

# ── 색: build_world.py 1구역 색을 이어 쓴 팔레트 그림 한 장 ──
COLORS = [("wall", 222, 186, 194), ("biscuit", 196, 142, 158), ("biscuit_dot", 170, 118, 134), ("stripe", 240, 224, 206),
          ("cream", 246, 236, 222), ("icing", 250, 241, 230), ("glass", 168, 198, 216), ("shine", 194, 216, 228),
          ("pink", 218, 160, 178), ("sill", 236, 218, 198),
          ("cookie", 214, 176, 130), ("cookie_edge", 188, 146, 104), ("choco", 104, 76, 64), ("butter", 230, 204, 158), ("butter_edge", 206, 172, 124)]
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

def loft(xs, section, color):
    """x마다 같은 점 개수의 닫힌 (y, z) 단면을 이어 붙이고 양 끝을 평평하게 막는다. color는 이름 또는 함수(변 번호)."""
    pick = color if callable(color) else (lambda j: color)
    rings = [[bm.verts.new((x, y, z)) for y, z in section(x)] for x in xs]
    n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), pick(j))
    face(rings[0][::-1], pick(0)); face(rings[-1], pick(0))

def prism(outline, y_back, y_front, color):
    """(x, z) 윤곽을 앞뒤로 두껍게 한 판."""
    a = [bm.verts.new((x, y_back, z)) for x, z in outline]; b = [bm.verts.new((x, y_front, z)) for x, z in outline]
    n = len(a); face(a[::-1], color); face(b, color)
    for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), color)

def box(x0, x1, z0, z1, y_back, y_front, color):
    prism([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y_back, y_front, color)

def arch(half, bottom, spring, seg=14):
    return [(-half, bottom), (half, bottom)] + [(half * math.cos(math.pi * i / seg), spring + half * math.sin(math.pi * i / seg)) for i in range(seg + 1)]

# ── 1. 벽 몸통: 비스킷 굽도리 + 벽 + 얇은 띠 (한 단면을 옆으로 쭉) ──
BODY = [(3, 0), (-2.5, 0), (-2.8, 0.3), (-2.8, 3.1), (-2.6, 3.65), (-2.1, 4), (-1.4, 4), (-1.4, 5.8), (-1.8, 6.0), (-1.8, 7.0),
        (-1.4, 7.2), (-1.4, 32.5), (3, 32.5)]
BODY_COLOR = ["biscuit"] * 6 + ["wall"] + ["stripe"] * 3 + ["wall"] * 3
loft([-W, W], lambda x: BODY, lambda j: BODY_COLOR[j])
for k in range(14):  # 비스킷 구멍 무늬: 3스터드 간격이라 옆 칸과도 이어짐
    cx = -W + 1.5 + 3 * k
    prism([(cx + 0.36 * math.cos(math.tau * i / 6), 1.75 + 0.36 * math.sin(math.tau * i / 6)) for i in range(6)], -2.6, -2.9, "biscuit_dot")

# ── 2. 크림 아이싱: 물방울 길이는 제각각, 양 끝 단면은 똑같음 ──
BASE = 31.2
DRIPS = [(-18.6, 1.7, 1.5), (-14.8, 2.1, 2.2), (-11.1, 1.6, 1.1), (-7.4, 2.1, 1.8), (-3.6, 1.7, 1.1), (0.2, 2.1, 2.0),
         (4.0, 1.7, 1.0), (7.7, 2.0, 1.8), (11.5, 1.7, 2.2), (14.9, 1.6, 1.2), (18.6, 1.7, 1.8)]  # 가운데, 폭 절반, 길이
def drip(x):
    for c, w, l in DRIPS:
        if abs(x - c) < w: return l * (1 - (abs(x - c) / w) ** 2.4) ** 0.8
    return 0.0
def icing(x):
    d = drip(x); b = BASE - d; y = -2.15 - 0.2 * d
    return [(3, 32.5), (-1.0, 32.5), (-1.0, b + 0.3), (-1.6, b), (y + 0.15, b + 0.25), (y, b + 0.8), (-2.6, 32.9), (-2.3, 33.6), (-1.5, H), (3, H)]
xs = {-W, W}
for c, w, l in DRIPS:
    xs |= {round(c + w * u, 4) for u in (-1, -0.76, -0.36, 0.36, 0.76, 1)}  # 가운데를 넓게 잡아 끝이 둥글다
loft(sorted(xs), icing, "icing")

# ── 3. 아치 창문: 틀 + 유리 + 십자살 + 창턱 ──
outer, inner = arch(6.5, 9.0, 19.1), arch(5.5, 10.0, 19.1)
mid = arch(6.2, 9.3, 19.1)
loops = [[bm.verts.new((x, y, z)) for x, z in pts] for pts, y in ((outer, -1.0), (outer, -2.1), (mid, -2.4), (inner, -2.4), (inner, -1.0))]
for a, b in zip(loops, loops[1:] + loops[:1]):
    for j in range(len(a)): face((a[j], a[(j + 1) % len(a)], b[(j + 1) % len(a)], b[j]), "cream")
prism(arch(5.8, 9.7, 19.1), -1.1, -1.6, "glass")
for x, w in ((-4.6, 1.3), (-2.6, 0.6)):  # 유리에 비친 빛
    prism([(x, 11.2), (x + w, 11.2), (x + w + 1.3, 15.6), (x + 1.3, 15.6)], -1.5, -1.68, "shine")
box(-0.4, 0.4, 9.6, 25.0, -1.2, -2.15, "cream")
box(-5.8, 5.8, 16.6, 17.4, -1.2, -2.05, "cream")
loft([-7.5, 7.5], lambda x: [(-1.0, 8), (-2.6, 8), (-3, 8.35), (-3, 9.1), (-2.7, 9.4), (-1.0, 9.4)], "sill")

# ── 4. 줄무늬 차양 ──
for k in range(8):
    x0 = -8 + 2 * k
    def awning(x):
        b = 26.8 - 0.8 * math.sqrt(max(0, 1 - (x - x0 - 1) ** 2))
        return [(-1.0, 29), (-1.7, 28.9), (-2.5, 28.25), (-2.95, 27.3), (-2.95, b), (-2.6, b), (-2.6, 27.1), (-1.0, 27.1)]
    loft([x0 + 1 - math.cos(math.pi * i / 4) for i in range(5)], awning, "cream" if k % 2 else "pink")

# ── 5. 벽에 반쯤 박힌 과자 (기둥이 가리는 양 끝 5스터드는 비움) ──
def snack(x, z, spin, tilt, outline, bits, color, edge, bit_color):
    """outline: (u, v) 윤곽. bits: (u, v, 반지름) 초코칩이나 구멍 무늬. tilt만큼 기울여 한쪽이 더 깊이 박힌다."""
    M = Matrix.Translation((x, -1.4, z)) @ Matrix.Rotation(math.radians(spin), 4, "Y") @ Matrix.Rotation(math.radians(tilt), 4, "X")
    def slab(layers, side, top):
        rings = [[bm.verts.new(M @ Vector((u, -d, v))) for u, v in pts] for pts, d in layers]
        n = len(rings[0]); face(rings[0][::-1], side); face(rings[-1], top)
        for a, b in zip(rings, rings[1:]):
            for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), side)
    slab([(outline, -0.8), (outline, 0.4), ([(u * 0.88, v * 0.88) for u, v in outline], 0.65)], edge, color)
    for u, v, s in bits:
        slab([([(u - s, v), (u, v - s), (u + s, v), (u, v + s)], 0.45), ([(u - s * 0.7, v), (u, v - s * 0.7), (u + s * 0.7, v), (u, v + s * 0.7)], 0.82)], bit_color, bit_color)

def disc(rad): return [(rad * math.cos(math.tau * i / 10), rad * math.sin(math.tau * i / 10)) for i in range(10)]
RECT = [(-1.9, -0.9), (-1.6, -1.2), (1.6, -1.2), (1.9, -0.9), (1.9, 0.9), (1.6, 1.2), (-1.6, 1.2), (-1.9, 0.9)]
HEART = [(0, -1.6), (0.9, -0.8), (1.5, 0.1), (1.45, 0.85), (0.85, 1.25), (0.3, 1.1), (0, 0.7), (-0.3, 1.1), (-0.85, 1.25), (-1.45, 0.85), (-1.5, 0.1), (-0.9, -0.8)]
CHIPS = [(-0.45, 0.45, 0.17), (0.4, 0.5, 0.14), (0.5, -0.3, 0.17), (-0.3, -0.45, 0.15)]
for x, z, rad, spin, tilt in ((-11.8, 22.6, 2.1, 10, 9), (13.0, 17.6, 1.7, 75, -9), (10.4, 11.6, 2.0, 200, 8)):
    snack(x, z, spin, tilt, disc(rad), [(u * rad, v * rad, s * rad) for u, v, s in CHIPS], "cookie", "cookie_edge", "choco")
for x, z, spin, tilt in ((-12.9, 11.6, -18, 8), (11.4, 23.6, 24, -8)):
    snack(x, z, spin, tilt, RECT, [(-1, 0, 0.2), (0, 0, 0.2), (1, 0, 0.2)], "butter", "butter_edge", "cookie_edge")
snack(-10.2, 16.8, 12, -8, HEART, [], "pink", "biscuit", "pink")

# ── 6. 마무리: 메시 하나 + 재질 하나 ──
bm.normal_update()  # 면 방향을 먼저 계산해야 오목한 끝면이 제대로 쪼개진다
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
