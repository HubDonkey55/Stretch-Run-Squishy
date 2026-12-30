# 1구역·로비 디저트 받침대: 한 조각 자른 딸기 케이크 (지름 13 x 높이 15.7 스터드, 자른 면이 앞 -Y)
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (같은 이름의 받침대만 새로 만들고 다른 오브젝트는 건드리지 않습니다)
# 게임에서는 1구역 1배, 로비 1.15배와 0.85배로 쓴다.
import bpy, bmesh, math

NAME = "CakeStand"
LOCATION = globals().get("STAND_LOCATION", (0, 0, 0))

old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

COLORS = [("china", 246, 236, 222), ("pink", 218, 160, 178), ("sponge", 230, 202, 150), ("cream", 250, 241, 230),
          ("jam", 186, 92, 104), ("icing", 228, 165, 185), ("berry", 196, 84, 96)]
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
def stack(rings, colors):
    """점 개수가 같은 고리들을 아래에서 위로 잇고 양 끝을 막는다. colors는 이름 하나 또는 층마다 하나씩."""
    if isinstance(colors, str): colors = [colors] * (len(rings) - 1)
    rings = [[bm.verts.new(p) for p in ring] for ring in rings]; n = len(rings[0])
    for a, b, c in zip(rings, rings[1:], colors):
        for j in range(n): face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), c)
    face(rings[0][::-1], colors[0]); face(rings[-1], colors[-1])
def circle(r, z, seg, cx=0, cy=0, wave=0, lobes=0):
    return [((cx + r * (1 + wave * math.cos(lobes * a)) * math.cos(a)), cy + r * (1 + wave * math.cos(lobes * a)) * math.sin(a), z)
            for a in (math.tau * i / seg for i in range(seg))]

# ── 1. 받침 발과 잘록한 기둥, 분홍 고리 ──
POLE = [(0, 2.9), (0.3, 3.0), (0.75, 2.75), (1.1, 1.5), (2.2, 0.85), (3.6, 0.75), (3.8, 1.15), (4.3, 1.15), (4.5, 0.75), (6.0, 1.0), (7.3, 2.3)]
stack([circle(r, z, 10) for z, r in POLE], ["china"] * 5 + ["pink"] * 3 + ["china"] * 2)

# ── 2. 물결 접시 ──
W = 0.03
stack([circle(2.0, 7.0, 24), circle(6.0, 7.35, 24, wave=W, lobes=8), circle(6.5 / (1 + W), 7.65, 24, wave=W, lobes=8),
       circle(6.4 / (1 + W), 7.95, 24, wave=W, lobes=8), circle(5.7, 7.8, 24)], ["china", "pink", "pink", "china"])

# ── 3. 한 조각 자른 케이크: 시트 사이에 크림과 잼 ──
CUT = math.radians(27)  # 자른 자리 각도의 절반
A0, A1 = -math.pi / 2 + CUT, math.pi * 1.5 - CUT
def wedge(r, z, apex_z, angles):  # angles: (각도, 아래로 흘러내린 길이)
    return [(r * math.cos(a), r * math.sin(a), z - d) for a, d in angles] + [(0, 0.3, apex_z)]
side = [(A0 + (A1 - A0) * i / 14, 0) for i in range(15)]
LAYERS = [(7.6, "sponge"), (9.2, "cream"), (9.6, "jam"), (9.85, "sponge"), (11.1, "cream"), (11.5, "jam"), (11.75, "sponge"), (13, None)]
stack([wedge(5.0, z, z, side) for z, _ in LAYERS], [c for _, c in LAYERS[:-1]])

# ── 4. 흘러내린 분홍 아이싱 (자른 면에서는 케이크 위에만 얹힘) ──
edge = [(A0, 0)]
for k, length in enumerate((0.7, 1.05, 0.6, 0.95, 0.7, 1.05)):
    w = (A1 - A0) / 12; c = A0 + w * (2 * k + 1)
    edge += [(c + w * u, length * (1 - abs(u) ** 2.4) ** 0.8) for u in (-0.76, -0.36, 0.36, 0.76)] + [(c + w, 0)]
flat = [(a, 0) for a, _ in edge]
stack([wedge(4.9, 13.0, 13.0, flat), wedge(5.2, 13.05, 13.02, edge), wedge(5.45, 13.3, 13.2, edge),
       wedge(5.45, 13.6, 13.6, flat), wedge(5.15, 13.9, 13.85, flat), wedge(4.7, 14.0, 14.0, flat)], "icing")

# ── 5. 크림 다섯 덩이와 딸기 다섯 개 ──
for k in range(5):
    a = A0 + (A1 - A0) * (k + 0.5) / 5; cx, cy = 3.5 * math.cos(a), 3.5 * math.sin(a)
    stack([circle(1.15, 13.9, 6, cx, cy), circle(1.2, 14.2, 6, cx, cy), circle(0.75, 14.65, 6, cx, cy)], "cream")
    stack([circle(0.6, 14.45, 6, cx, cy), circle(0.82, 14.8, 6, cx, cy), circle(0.55, 15.35, 6, cx, cy), circle(0.15, 15.7, 6, cx, cy)], "berry")

# ── 6. 마무리: 메시 하나 + 재질 하나 ──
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
