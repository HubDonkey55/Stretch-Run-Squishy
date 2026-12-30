# 1구역 베이커리 벽 기둥: 초콜릿 웨하스 (폭 9 x 높이 34 x 두께 5 스터드, 앞면은 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 기둥만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
# 놓는 자리: 벽 두 칸이 만나는 곳, 벽 중심보다 3.5 앞. 분홍 벽면에 0.4 파묻혀 틈이 없다.
import bpy, bmesh, math
from mathutils import Vector

NAME = "BakeryPillar"
LOCATION = globals().get("PILLAR_LOCATION", (0, 0, 0))

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

# ── 색: 크림과 아이싱은 벽과 같은 값 ──
COLORS = [("wafer", 142, 100, 78), ("groove", 114, 78, 61), ("cream", 246, 236, 222), ("icing", 250, 241, 230),
          ("choco", 80, 57, 50), ("choco_light", 94, 67, 58), ("cherry", 196, 84, 96)]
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
def stack(rings, color):
    """점 개수가 같은 고리들을 이어 붙이고 양 끝을 막는다. color는 이름 또는 함수(변 번호)."""
    pick = color if callable(color) else (lambda j: color)
    rings = [[bm.verts.new(p) for p in ring] for ring in rings]; n = len(rings[0])
    for a, b in zip(rings, rings[1:]):
        for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), pick(j))
    face(rings[0][::-1], pick(0)); face(rings[-1], pick(0))

EDGE, SIDE = 0.94, 0.88  # 모서리를 살짝 깎은 네모 둘레 (-1~1)
def box_ring(hx, hy, z):
    return [(x * hx, y * hy, z) for x, y in ((-EDGE, -1), (EDGE, -1), (1, -SIDE), (1, SIDE), (EDGE, 1), (-EDGE, 1), (-1, SIDE), (-1, -SIDE))]

# ── 1. 초콜릿 받침 ──
stack([box_ring(4.3, 2.3, 0), box_ring(4.5, 2.5, 0.3), box_ring(4.5, 2.5, 3.2), box_ring(4.35, 2.4, 3.75), box_ring(4.1, 2.3, 4)], "choco")

# ── 2. 웨하스 몸통: 판 세 장 사이에 크림 두 겹, 앞판에는 얕은 가로 홈 ──
Z0, Z1 = 3.5, 30.5
def slab(profile, half, color): stack([[(x, y, z) for y, z in profile] for x in (-half, half)], color)
front, tones = [(-1.2, Z0)], ["wafer"]
def add(y, z, tone): front.append((y, z)); tones.append(tone)
add(-2.1, Z0, "wafer")
for k in range(9):
    z = 8.6 + 2.4 * k
    add(-2.1, z - 0.32, "groove"); add(-1.85, z - 0.12, "groove"); add(-1.85, z + 0.12, "groove"); add(-2.1, z + 0.32, "wafer")
add(-2.1, Z1, "wafer"); add(-1.2, Z1, "wafer")
slab(front, 3.9, lambda j: tones[j])
rect = lambda a, b: [(b, Z0), (a, Z0), (a, Z1), (b, Z1)]
slab(rect(-1.3, -0.25), 3.8, "cream"); slab(rect(-0.35, 0.35), 3.9, "wafer")
slab(rect(0.25, 1.3), 3.8, "cream"); slab(rect(1.2, 2.1), 3.9, "wafer")

# ── 3. 초콜릿에 담근 자국: 윗선이 물결 ──
P = [(-EDGE + 2 * EDGE * i / 10, -1) for i in range(11)] + [(1, -SIDE + 2 * SIDE * i / 4) for i in range(5)]
P += [(EDGE, 1), (0, 1), (-EDGE, 1)] + [(-1, SIDE - 2 * SIDE * i / 4) for i in range(5)]
def wave(x, y): return 7.0 + 0.65 * math.sin(x * 5.2 + 0.6) + 0.35 * math.sin(y * 2.4 + 1.1)
ring = lambda hx, hy, z: [(x * hx, y * hy, z(x, y) if callable(z) else z) for x, y in P]
stack([ring(4.1, 2.28, 3.6), ring(4.1, 2.28, lambda x, y: wave(x, y) - 0.25), ring(3.98, 2.18, wave), ring(3.5, 1.75, 5)], "choco_light")

# ── 4. 흘러내린 아이싱: 앞에 세 방울, 옆에 한 방울씩 ──
U = (-0.76, -0.36, 0.36, 0.76)
def drip(u, l): return l * (1 - abs(u) ** 2.4) ** 0.8
Q = [(-EDGE, -1, 0)]
for c, w, l in ((-0.62, 0.32, 1.7), (0.04, 0.34, 2.6), (0.66, 0.28, 1.3)):
    Q += [(c + w * u, -1, drip(u, l)) for u in U] + [(c + w, -1, 0)]
Q += [(1, -SIDE, 0)] + [(1, 0.8 * u, drip(u, 1.9)) for u in U] + [(1, SIDE, 0), (EDGE, 1, 0), (-EDGE, 1, 0), (-1, SIDE, 0)]
Q += [(-1, -0.8 * u, drip(u, 1.5)) for u in U] + [(-1, -SIDE, 0)]
def ice(hx, hy, z, follow=True): return [(x * hx, y * hy, z - d if follow else z) for x, y, d in Q]
stack([ice(3.6, 1.8, 30, False), ice(3.95, 2.15, 29.65), ice(4.2, 2.35, 29.6), ice(4.4, 2.46, 30.05),
       ice(4.4, 2.46, 30.4, False), ice(4.15, 2.3, 30.85, False), ice(3.7, 1.95, 31, False)], "icing")

# ── 5. 짜 올린 크림과 체리 ──
SEG = 15
def swirl(r, z, turn): return [(r * (1 + 0.1 * math.cos(5 * (a - turn))) * math.cos(a), r * (1 + 0.1 * math.cos(5 * (a - turn))) * math.sin(a), z)
                               for a in (math.tau * i / SEG for i in range(SEG))]
stack([swirl(r, z, t) for r, z, t in ((1.9, 30.8, 0), (2.2, 31.3, 0.15), (1.95, 31.75, 0.35), (1.55, 32.1, 0.55), (1.25, 32.5, 0.75), (0.7, 32.95, 0.95))], "cream")
stack([[(0.75 * math.sin(p) * math.cos(math.tau * i / 9), 0.75 * math.sin(p) * math.sin(math.tau * i / 9), 33.25 - 0.75 * math.cos(p) / math.cos(0.3))
        for i in range(9)] for p in (0.3 + (math.pi - 0.6) * k / 5 for k in range(6))], "cherry")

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
