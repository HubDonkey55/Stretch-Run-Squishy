# 1구역·로비 밀가루 포대 세 개 (가로 11 x 높이 9.5 x 깊이 6.5 스터드, 그림 있는 쪽이 앞 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 포대만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
import bpy, bmesh, math
from mathutils import Matrix, Vector

NAME = "FlourSacks"
LOCATION = globals().get("SACKS_LOCATION", (0, 0, 0))

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

COLORS = [("sack", 232, 214, 188), ("sack_fold", 216, 194, 166), ("flour", 252, 247, 240), ("pink", 218, 160, 178),
          ("choco", 104, 74, 62), ("wood", 176, 136, 100), ("wood_dark", 146, 108, 78), ("wheat", 200, 152, 92)]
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
def oval(rx, ry, z, seg, e=2.0, pleat=0.0, cx=0.0, cy=0.0):
    """e가 클수록 네모난 둘레. pleat는 끈 근처의 주름."""
    ring = []
    for i in range(seg):
        a = math.tau * i / seg
        r = (abs(math.cos(a) / rx) ** e + abs(math.sin(a) / ry) ** e) ** (-1 / e) * (1 + (pleat if i % 2 else -pleat))
        ring.append((cx + r * math.cos(a), cy + r * math.sin(a), z))
    return ring
def picture(outline, front, color, at, thick=0.5):  # 앞면에 얹은 얇은 그림
    stack([[(x, y, z) for x, z in outline] for y in (front, front + thick)], color, at)

# ── 1. 끈으로 묶은 포대: 바닥은 퍼지고 위는 조임 ──
def tied(at, hx, hy, h, rope, lean=0.0):
    # 높이 비율, 폭 비율, 네모난 정도, 주름
    rows = [(0, 0.86, 3.2, 0), (0.07, 0.97, 3.2, 0), (0.3, 1.0, 3.2, 0), (0.58, 0.95, 3, 0), (0.78, 0.74, 2.6, 0.03), (0.9, 0.36, 2.1, 0.07),
            (0.92, 0.36, 2, 0), (0.985, 0.36, 2, 0), (0.99, 0.27, 2, 0.08), (1.13, 0.46, 2, 0.12), (1.1, 0.2, 2, 0.05)]
    shift = lambda t: lean * max(0, min(1, (t - 0.45) / 0.45)) ** 1.5
    stack([oval(hx * r, hy * r if t < 0.85 else hx * r, h * t, 14, e, p, shift(t)) for t, r, e, p in rows],
          ["sack"] * 5 + [rope] * 3 + ["sack_fold", "sack_fold"], at)

LEFT = Matrix.Translation((-2.75, 0.6, 0))
tied(LEFT, 2.75, 2.65, 4.6, "pink", -1.1)
HEART = [(0, -0.95), (0.6, -0.4), (1.0, 0.15), (0.95, 0.6), (0.55, 0.85), (0.18, 0.75), (0, 0.5), (-0.18, 0.75), (-0.55, 0.85), (-0.95, 0.6), (-1.0, 0.15), (-0.6, -0.4)]
picture([(x, z + 2.0) for x, z in HEART], -2.76, "pink", LEFT)

TOP = Matrix.Translation((-0.95, 0.75, 3.95)) @ Matrix.Rotation(math.radians(3), 4, "Y") @ Matrix.Rotation(math.radians(-7), 4, "Z")
tied(TOP, 2.2, 2.1, 4.85, "choco", 0.2)
FRONT = -2.2
picture([(-0.07, 0.75), (0.07, 0.75), (0.07, 2.9), (-0.07, 2.9)], FRONT + 0.03, "wheat", TOP)
grain = lambda x, z, a: [(x + u * math.cos(a) - v * math.sin(a), z + u * math.sin(a) + v * math.cos(a)) for u, v in ((0, -0.36), (0.19, 0), (0, 0.36), (-0.19, 0))]
for k in range(3):
    for s in (-1, 1): picture(grain(s * 0.34, 1.65 + 0.5 * k, -s * 0.6), FRONT, "wheat", TOP)
picture(grain(0, 3.15, 0), FRONT, "wheat", TOP)

# ── 2. 입구를 접어 연 포대, 소복한 밀가루, 나무 주걱 ──
CX, CY = 2.95, 0.5
stack([oval(2.55 * r, 2.55 * r, z, 14, e, 0, CX, CY) for z, r, e in ((0, 0.86, 3.2), (0.3, 0.97, 3.2), (1.4, 1.0, 3.2), (2.7, 0.9, 2.8), (2.95, 0.88, 2.6),
       (2.75, 0.98, 2.6), (3.0, 1.0, 2.6), (3.55, 0.96, 2.5), (3.65, 0.88, 2.5), (3.4, 0.8, 2.5))], ["sack"] * 4 + ["sack_fold"] * 5)
stack([oval(2.12, 2.12, 3.2, 12, 2.4, 0, CX, CY), oval(2.0, 2.0, 3.6, 12, 2.3, 0, CX, CY), oval(1.35, 1.35, 4.2, 12, 2, 0, CX, CY), oval(0.5, 0.5, 4.6, 12, 2, 0, CX, CY)], "flour")
SPOON = Matrix.Translation((3.5, 0.4, 3.9)) @ Matrix.Rotation(math.radians(14), 4, "Y") @ Matrix.Rotation(math.radians(-12), 4, "X")
stack([oval(0.17, 0.17, 0, 6), oval(0.15, 0.15, 2.1, 6)], "wood", SPOON)
picture([(0.2, 1.9), (0.5, 2.3), (0.55, 2.9), (0.3, 3.35), (-0.3, 3.35), (-0.55, 2.9), (-0.5, 2.3), (-0.2, 1.9)], -0.12, "wood", SPOON, 0.24)

# ── 3. 바닥 앞쪽: 밀가루 더미와 밀대 (앞으로 튀어나오지 않게) ──
stack([oval(1.5, 0.95, 0, 11, 2, 0, 2.7, -2.3), oval(1.1, 0.72, 0.28, 11, 2, 0, 2.6, -2.3), oval(0.4, 0.3, 0.55, 11, 2, 0, 2.55, -2.3)], "flour")
PIN = Matrix.Translation((-4.9, -2.62, 0.4)) @ Matrix.Rotation(math.pi / 2, 4, "Y")
stack([oval(r, r, h, 8) for h, r in ((0, 0.14), (0.1, 0.2), (0.85, 0.16), (0.9, 0.4), (3.9, 0.4), (3.95, 0.16), (4.7, 0.2), (4.8, 0.14))],
      ["wood_dark", "wood_dark", "wood", "wood", "wood", "wood_dark", "wood_dark"], PIN)

# ── 4. 마무리: 메시 하나 + 재질 하나 ──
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
