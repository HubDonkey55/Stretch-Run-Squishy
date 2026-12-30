# 로블록스 베이커리 월드용 로우폴리 컵케이크 나무
# Blender에서: Scripting 탭 > 이 파일 열기 > 실행. (다른 오브젝트는 건드리지 않습니다)
import bpy, bmesh, math, random
from mathutils import Vector, Matrix

NAME = "CupcakeTree"
# ── 1. 현재 오브젝트 확인 ─────────────────────────
print("현재 오브젝트:", [(o.name, o.type) for o in bpy.data.objects])
# ── 2. 기본 Cube 삭제 (꼭짓점 8개인 기본 상태일 때만) ──
cube = bpy.data.objects.get("Cube")
if cube and cube.type == "MESH" and len(cube.data.vertices) == 8 and not cube.modifiers:
    bpy.data.objects.remove(cube, do_unlink=True); print("기본 Cube를 지웠습니다")
old = bpy.data.objects.get(NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)

# ── 3. 색: 베이커리 월드의 파스텔 톤을 작은 팔레트 그림 한 장에 모음 ──
COLORS = [("bark", 122, 94, 74), ("bark_light", 150, 118, 92), ("pink", 228, 161, 182), ("cream", 250, 243, 230),
          ("sponge", 214, 178, 132), ("frost", 240, 199, 212), ("frost_shade", 226, 176, 194), ("cherry", 196, 84, 96),
          ("green", 109, 152, 98), ("mint", 152, 208, 180), ("yellow", 227, 208, 140), ("sky", 158, 196, 227),
          ("grass", 134, 166, 112), ("grass_dark", 112, 144, 94), ("white", 255, 252, 246), ("choco", 96, 70, 58)]
INDEX = {c[0]: i for i, c in enumerate(COLORS)}
CELL, GRID = 16, 4
img = bpy.data.images.get("CupcakeTree_Palette") or bpy.data.images.new("CupcakeTree_Palette", CELL * GRID, CELL * GRID)
px = [1.0] * (CELL * GRID) ** 2 * 4
for y in range(CELL * GRID):
    for x in range(CELL * GRID):
        c = COLORS[(y // CELL) * GRID + x // CELL]; k = (y * CELL * GRID + x) * 4
        px[k:k + 3] = [c[1] / 255, c[2] / 255, c[3] / 255]
img.pixels = px; img.pack()

bm = bmesh.new(); uv = bm.loops.layers.uv.new("UVMap")
def paint(face, color):
    i = INDEX[color]; p = ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)
    for loop in face.loops: loop[uv].uv = p
def lathe(levels, seg, color, radius=None, at=Matrix(), cap_bottom=True, cap_top=True):
    """levels: (높이, 반지름[, x, y]) 목록. radius(각도, 층)으로 모양을 바꾸고, color는 이름 또는 함수."""
    rings = []
    for j, lv in enumerate(levels):
        z, r = lv[0], lv[1]; ox, oy = (lv[2], lv[3]) if len(lv) > 2 else (0, 0); ring = []
        for i in range(seg):
            a = i / seg * math.tau; k = radius(a, j, i) if radius else 1
            ring.append(bm.verts.new(at @ Vector((ox + math.cos(a) * r * k, oy + math.sin(a) * r * k, z))))
        rings.append(ring)
    pick = color if callable(color) else (lambda i, j: color)
    for j in range(len(rings) - 1):
        for i in range(seg):
            n = (i + 1) % seg; paint(bm.faces.new((rings[j][i], rings[j][n], rings[j + 1][n], rings[j + 1][i])), pick(i, j))
    if cap_bottom: paint(bm.faces.new(rings[0][::-1]), pick(0, 0))
    if cap_top: paint(bm.faces.new(rings[-1]), pick(0, len(rings) - 2))
def tube(points, radii, seg, color):
    rings = []
    for j, p in enumerate(points):
        d = (points[min(j + 1, len(points) - 1)] - points[max(j - 1, 0)]).normalized()
        q = Vector((0, 0, 1)).rotation_difference(d).to_matrix()
        rings.append([bm.verts.new(p + q @ Vector((math.cos(i / seg * math.tau) * radii[j], math.sin(i / seg * math.tau) * radii[j], 0))) for i in range(seg)])
    for j in range(len(rings) - 1):
        for i in range(seg): paint(bm.faces.new((rings[j][i], rings[j][(i + 1) % seg], rings[j + 1][(i + 1) % seg], rings[j + 1][i])), color)
    paint(bm.faces.new(rings[0][::-1]), color); paint(bm.faces.new(rings[-1]), color)
def blob(center, size, color, seg=10, rows=6, turn=Matrix()):
    lv = [(-math.cos(math.pi * (j + 0.35) / (rows - 0.3)) , math.sin(math.pi * (j + 0.35) / (rows - 0.3))) for j in range(rows)]
    lathe(lv, seg, color, at=Matrix.Translation(center) @ turn @ Matrix.Diagonal((*size, 1)))

def cupcake(at, s, pleats, seg, rows, lobes):
    M = Matrix.Translation(at) @ Matrix.Scale(s, 4)
    # 종이컵: 주름마다 분홍과 크림색이 번갈아
    lathe([(0, 2.9), (0.35, 3.1), (4.2, 4.5), (4.5, 4.6)], pleats * 2, lambda i, j: "pink" if (i // 2) % 2 else "cream",
          radius=lambda a, j, i: 1.05 if i % 2 else 0.95, at=M)
    lathe([(4.3, 4.35), (4.9, 4.75), (5.3, 4.5)], seg, "sponge", at=M)
    # 크림: 꽃 모양 단면을 비틀며 올려 소용돌이로
    lv = []
    for j in range(rows):
        t = j / (rows - 1); wave = 0.42 * math.sin(t * math.pi * 5.0) * (1 - t)
        lv.append((5.0 + 6.6 * t ** 0.92, max(0.18, 5.0 * (1 - t) ** 0.8 + wave) if j else 4.4))
    tw = 2.6
    shape = lambda a, j, i: 1 + 0.13 * math.cos(lobes * (a - tw * j / (rows - 1)))
    lathe(lv, seg, lambda i, j: "frost" if math.cos(lobes * ((i + 0.5) / seg * math.tau - tw * (j + 0.5) / (rows - 1))) > -0.25 else "frost_shade", radius=shape, at=M)
    return M, lv

# ── 4. 만들기 (1단위 = 1스터드 기준, 높이 약 20) ──────
lathe([(0, 4.6), (0.45, 4.3), (0.75, 3.2)], 14, lambda i, j: "grass" if j else "grass_dark", radius=lambda a, j, i: 1 + 0.07 * math.sin(a * 3 + 1))
lathe([(0.4, 1.95), (1.2, 1.35), (3.0, 1.05, 0.12, 0), (5.2, 0.95, 0.2, 0.05), (7.0, 1.15, 0.08, 0), (7.9, 1.9)], 10,
      lambda i, j: "bark_light" if i % 5 == 0 else "bark", radius=lambda a, j, i: 1 + (0.16 if j == 0 else 0.05) * math.cos(a * 5))
for a in (0.5, 2.7, 4.7):  # 뿌리
    d = Vector((math.cos(a), math.sin(a), 0)); tube([d * 1.0 + Vector((0, 0, 1.3)), d * 2.0 + Vector((0, 0, 0.75)), d * 3.0 + Vector((0, 0, 0.45))], [0.6, 0.45, 0.15], 6, "bark")
M, frosting = cupcake(Vector((0, 0, 7.4)), 1.0, 14, 30, 15, 6)
top = Vector((0, 0, 7.4 + 11.6))
blob(top + Vector((0, 0, 0.75)), (1.15, 1.15, 1.08), "cherry", 12, 7)
tube([top + Vector(p) for p in ((0, 0, 1.6), (0.12, 0, 2.3), (0.5, 0, 2.95))], [0.13, 0.1, 0.12], 5, "bark")
blob(top + Vector((0.95, 0, 2.75)), (0.62, 0.3, 0.09), "green", 6, 4, Matrix.Rotation(0.45, 4, "Y"))
# 가지 끝에 열린 미니 컵케이크
for a, z, s, L in ((0.25, 4.3, 0.27, 3.6), (math.pi + 0.35, 5.2, 0.23, 3.3)):
    d = Vector((math.cos(a), math.sin(a), 0)); end = d * L + Vector((0, 0, z + 1.1))
    tube([Vector((0.15, 0, z)), d * L * 0.55 + Vector((0, 0, z + 0.35)), end], [0.42, 0.32, 0.4], 6, "bark")
    cupcake(end - Vector((0, 0, 0.1)), s, 6, 12, 6, 4)
    blob(end + Vector((0, 0, 11.6 * s + 0.12)), (0.3, 0.3, 0.3), "cherry", 6, 4)
# 스프링클: 크림 표면에 반쯤 박음
random.seed(7); pal = ["mint", "yellow", "sky", "white", "cherry"]
for n in range(22):
    j = 2 + n % 8; z, r = frosting[j]; a = n * 2.399
    r *= 1 + 0.13 * math.cos(6 * (a - 2.6 * j / 14)); out = Vector((math.cos(a), math.sin(a), 0.45)).normalized()
    side = out.cross(Vector((0, 0, 1))).normalized(); spin = random.uniform(0, math.pi)
    d = (side * math.cos(spin) + out.cross(side) * math.sin(spin)) * 0.42
    c = Vector((math.cos(a) * r, math.sin(a) * r, 7.4 + z)) + out * 0.02
    tube([c - d, c + d], [0.15, 0.15], 5, pal[n % 5])

bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
me = bpy.data.meshes.new(NAME); bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = True
if hasattr(me, "set_sharp_from_angle"): me.set_sharp_from_angle(angle=math.radians(38))
ob = bpy.data.objects.new(NAME, me); bpy.context.scene.collection.objects.link(ob)
mat = bpy.data.materials.new("CupcakeTree_Mat"); mat.use_nodes = True
bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bsdf.inputs["Roughness"].default_value = 0.85
tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); me.materials.append(mat)
print(f"완성: 삼각형 {len(me.polygons)}개, 꼭짓점 {len(me.vertices)}개, 크기 {tuple(round(v, 1) for v in ob.dimensions)}")
print("남은 오브젝트:", [(o.name, o.type) for o in bpy.data.objects])
