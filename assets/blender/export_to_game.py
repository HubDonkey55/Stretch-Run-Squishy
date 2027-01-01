# assets/blender/의 모델(.fbx)을 게임이 읽는 데이터(src/models/*.luau)로 바꿉니다.
# 실행: blender -b -P assets/blender/export_to_game.py   (또는 bpy가 설치된 python)
# 일부만 바꿀 때는 이름을 뒤에 적습니다: python assets/blender/export_to_game.py MarketStand MarketKiosk
# 모델은 바닥 가운데가 원점, 앞면이 -Y, 1단위 = 1스터드, 재질 하나 + 팔레트 그림 하나여야 합니다.
import bpy, os, glob, sys
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "..", "..", "src", "models")
os.makedirs(OUT, exist_ok=True)
BASE = 92; MAXI = BASE * BASE - 1
def two(n):
    assert 0 <= n <= MAXI, n
    return chr(35 + n // BASE) + chr(35 + n % BASE)

# 가판대는 재질을 바꾸는 나무 몸통(MarketBody)과 그대로 두는 천막·간판(MarketCloth)으로 나눠 내보냅니다. 팔레트 색으로 나눕니다.
WOOD = {(206, 156, 100), (193, 134, 84), (146, 108, 78), (225, 173, 116), (230, 202, 150), (190, 150, 114)}
SPLIT = {"MarketStand": (("MarketBody", True), ("MarketCloth", False))}
FOLDERS = ("", "SquishyMarket", os.path.join("Festival", "Berry"), os.path.join("Festival", "Lobby"), os.path.join("Festival", "Wheel", "Kit"), "VillageBoard")  # 게임에 넣는 모델이 있는 폴더
FILES = sorted(p for d in FOLDERS for p in glob.glob(os.path.join(HERE, d, "*.fbx")))
ONLY = set(sys.argv[1:]) & {os.path.splitext(os.path.basename(p))[0] for p in FILES}
JOBS = [(path, name, wood) for path in FILES for base in [os.path.splitext(os.path.basename(path))[0]] if not ONLY or base in ONLY
        for name, wood in SPLIT.get(base, ((base, None),))]
for path, name, wood in JOBS:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=path)
    ob = next(o for o in bpy.data.objects if o.type == "MESH"); me = ob.data; me.calc_loop_triangles()
    img = next(i for i in bpy.data.images if i.size[0]); W, H = img.size; px = list(img.pixels); uvs = me.uv_layers.active.data
    M = ob.matrix_world; N = M.to_3x3().inverted().transposed()
    turn = lambda v: Vector((-v.x, v.z, v.y))  # Blender(Z 위, 앞 -Y) -> 로블록스(Y 위, 앞 -Z)
    def color(t):
        u = sum((Vector(uvs[l].uv) for l in t.loops), Vector((0, 0))) / 3; k = (min(H - 1, int(u.y % 1 * H)) * W + min(W - 1, int(u.x % 1 * W))) * 4
        return px[k:k + 3]
    tris = [(t, color(t)) for t in me.loop_triangles]
    if wood is not None: tris = [(t, c) for t, c in tris if (tuple(round(x * 255) for x in c) in WOOD) == wood]
    used = sorted({i for t, _ in tris for i in t.vertices}); new = {i: q for q, i in enumerate(used)}
    pts = [turn(M @ me.vertices[i].co) for i in used]
    lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)]); size = hi - lo
    verts, vid, vmap = [], {}, []
    for p in pts:  # 0~MAXI로 눈금을 매겨 짧게 저장
        k = tuple(round((p[i] - lo[i]) / size[i] * MAXI) for i in range(3)); vmap.append(vid.setdefault(k, len(vid)))
    verts = list(vid); norms, cols, faces = {}, {}, []
    for t, rgb in tris:
        v = [vmap[new[i]] for i in t.vertices]
        if len(set(v)) < 3: continue
        n = []
        for l in t.loops:
            d = turn(N @ Vector(me.corner_normals[l].vector)).normalized(); n.append(norms.setdefault(tuple(round((c + 1) * 45) for c in d), len(norms)))
        c = cols.setdefault(tuple(round(x * 91) for x in rgb), len(cols)); faces.append((*v, *n, c))
    center = (lo + hi) / 2
    src = f"""--!strict
-- {name}: assets/blender/export_to_game.py가 만든 파일입니다. 직접 고치지 마세요.
return {{{"" if not wood else chr(10) + chr(9) + "recolor = 0.6, -- 재질을 바꿀 때 모든 색을 새 색으로 바꾸고, 이 밝기를 기준으로 명암만 남깁니다"}
	size = Vector3.new({size.x:.4f}, {size.y:.4f}, {size.z:.4f}),
	center = Vector3.new({center.x:.4f}, {center.y:.4f}, {center.z:.4f}), -- 바닥 가운데에서 모델 중심까지
	vertices = [==[{''.join(two(a) for v in verts for a in v)}]==],
	normals = [==[{''.join(chr(35 + a) for v in norms for a in v)}]==],
	colors = [==[{''.join(chr(35 + a) for v in cols for a in v)}]==],
	faces = [==[{''.join(two(a) for f in faces for a in f[:6]) }]==],
	faceColors = [==[{''.join(chr(35 + f[6]) for f in faces)}]==],
}}
"""
    assert len(src) < 199000 and src.count(']==]') == 5, (name, len(src))
    open(os.path.join(OUT, name + ".luau"), "w", newline="\n").write(src)
    print(f"{name}: 면 {len(faces)} 점 {len(verts)} 법선 {len(norms)} 색 {len(cols)} 크기 {tuple(round(s, 1) for s in size)} 파일 {len(src) // 1000}KB")
