# 하늘에 뜨는 해와 달(데모). 방긋 웃는 해(SunFace), 해의 햇살 고리(SunRays, 게임에서 천천히 돈다), 쿨쿨 자는 초승달(SleepyMoon).
# 실행: python assets/blender/make_sky.py -> .blend, .fbx 저장. 그다음 export_to_game.py SunFace SunRays SleepyMoon
# 다른 모델과 달리 원점이 한가운데다(하늘에서 제자리로 돌기 때문). 앞면은 -Y. 자리와 움직임은 src/client/DayNight.luau
import bpy, bmesh, math, os, sys
from mathutils import Vector
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from kit import Model, move, oval, TAU

def sun_face(m):
    m.smooth = 60
    m.ball(0, 0, 0, 10, 5.4, 10, "sun", 32, 16)
    m.stack([[(10.1 * math.cos(TAU * i / 32), y, 10.1 * math.sin(TAU * i / 32)) for i in range(32)] for y in (0.4, 1.2)], "sun_deep")  # 얼굴 테두리
    for s in (-1, 1):
        r = (0, 0, s * 14)
        m.ball(s * 3.5, -4.75, 2.1, 1.15, 0.55, 1.65, "ink", 14, 8, rot=r); m.ball(s * 3.5 - 0.4, -5.3, 2.75, 0.42, 0.2, 0.5, "white", 8, 5); m.ball(s * 3.5 + 0.35, -5.3, 1.4, 0.2, 0.14, 0.24, "white", 8, 4)
        m.ball(s * 6.3, -3.95, -1.2, 1.7, 0.5, 1.0, "blush", 14, 6, rot=(0, 0, s * 32))
    # 활짝 벌린 입: 윗변이 살짝 처진 반달, 안쪽에 혀
    n = 12; top = [(-3 + 6 * i / n, -1.3 - 0.45 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    low = [(3 * math.cos(math.pi * i / n), -1.3 - 3.5 * math.sin(math.pi * i / n)) for i in range(1, n)]
    m.plate(top + low, -5.45, -3.2, "ink"); m.ball(0, -5.3, -3.75, 1.5, 0.3, 0.8, "tongue", 12, 6)

def sun_rays(m):
    m.smooth = 60; n = 16
    for i in range(n):  # 긴 햇살과 짧은 햇살이 번갈아. 끝이 둥근 물방울
        long = i % 2 == 0; L, w = (5.6, 1.9) if long else (3.6, 1.4); a = 360 * i / n
        rings = [oval(w * q, 1.1 * q, 10.9 + L * t, 10) for t, q in ((0, 0.5), (0.08, 0.85), (0.25, 1), (0.5, 0.82), (0.75, 0.52), (0.93, 0.26), (1, 0.1))]
        m.stack(rings, "sun_deep" if long else "sun", move(ry=a))

# 크레이터: (초승달을 따라 잰 각도, 단면에서의 각도(-90이 정면, 0이 바깥 가장자리), 반지름). 가운데 -30~30도는 얼굴 자리라 비운다
CRATERS = [(-76, -98, 1.55), (-55, -52, 1.0), (-52, -128, 0.75), (-98, -62, 0.8), (-34, -16, 1.15), (58, -128, 0.85), (52, -58, 1.25), (24, -14, 0.95), (76, -92, 0.7)]
def dent(m, spots):
    """spots(자리, 바깥 방향, 반지름)를 공으로 파낸다. 구멍 없이 실제로 움푹 들어간다."""
    def solid(src, name):
        bmesh.ops.triangulate(src.bm, faces=src.bm.faces[:]); bmesh.ops.recalc_face_normals(src.bm, faces=src.bm.faces[:])
        me = bpy.data.meshes.new(name); src.bm.to_mesh(me); src.bm.free(); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); return ob
    cut = Model("Cut")
    for p, out, r in spots:
        c = Vector(p) + Vector(out).normalized() * r * 0.75; cut.ball(*c, r * 1.25, color="crater", n=12, m=8)
    a, b = solid(m, "Body"), solid(cut, "Cut")
    mod = a.modifiers.new("dent", "BOOLEAN"); mod.object, mod.operation, mod.solver = b, "DIFFERENCE", "EXACT"
    done = a.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    m.bm = bmesh.new(); m.bm.from_mesh(done); m.uv = m.bm.loops.layers.uv["UVMap"]
    for f in m.bm.faces: f.material_index = 0
    bmesh.ops.remove_doubles(m.bm, verts=m.bm.verts[:], dist=0.002)
    for ob in (a, b): bpy.data.objects.remove(ob)

def moon(m):
    m.smooth = 28; rings, N = [], 26; lean = math.radians(-16)
    def slab(a):  # 각도 a(도)에서 초승달의 방향, 중심까지의 거리, 굵기
        f = max(0.0, math.cos(math.radians(a * 90 / 128))); return -math.cos(math.radians(a) + lean), math.sin(math.radians(a) + lean), 6.6 + 0.6 * (1 - f), 0.12 + 4.5 * f ** 0.8
    for i in range(N + 1):  # 두 끝이 뾰족한 통통한 초승달
        a = math.radians(-128 + 256 * i / N) ; f = math.cos(math.radians(-90 + 180 * i / N)); w = 0.12 + 4.5 * f ** 0.8; ro = 6.6 + 0.6 * (1 - f)
        ux, uz = -math.cos(a + lean), math.sin(a + lean)
        rings.append([(ux * (ro + w * math.cos(q)), 0.8 * w * math.sin(q), uz * (ro + w * math.cos(q))) for q in (TAU * j / 18 for j in range(18))])
    m.stack(rings, lambda l, j: "moon_deep" if j in (6, 7, 8, 9, 10, 11) else "moon")
    spots = []
    for a, q, r in CRATERS:
        ux, uz, ro, w = slab(a); c, s = math.cos(math.radians(q)), math.sin(math.radians(q))
        spots.append(((ux * (ro + w * c), 0.8 * w * s, uz * (ro + w * c)), (ux * c, s / 0.8, uz * c), r))
    dent(m, spots)
    cx, cz = -6.7, 0.0
    t = move(cx, 0, cz, ry=-10)
    for s in (-1, 1):  # 감은 눈: 아래로 휜 곡선과 속눈썹
        x = s * 1.85
        m.tube([(x - 1.05 + 2.1 * k / 8, -3.72 + 0.12 * abs(k - 4) / 4, 0.75 - 0.75 * math.sin(math.pi * k / 8)) for k in range(9)], [0.1] + [0.2] * 7 + [0.1], "ink", 6, t)
        for k in (-1, 0, 1): m.tube([(x + k * 0.6, -3.72, 0.1 + 0.2 * abs(k)), (x + k * 0.85, -3.72, -0.42 + 0.22 * abs(k))], [0.13, 0.07], "ink", 5, t)
        m.ball(s * 2.75, -3.2, -1.1, 0.85, 0.35, 0.5, "blush", 12, 6, t, (0, 0, s * 26))
    m.ball(0.1, -3.75, -1.55, 0.5, 0.28, 0.58, "ink", 12, 6, t)  # 새근새근 벌린 입
    m.ball(0.75, -4.0, -2.2, 0.42, 0.34, 0.55, "white", 10, 6, t)  # 침방울
    # 위쪽 끝에 씌운 수면 모자. 끝이 앞으로 늘어지고 방울이 달림
    hat = move(-2.5, 0, 9.1, ry=48)
    m.stack([oval(r, r * 0.9, z, 18) for r, z in ((2.9, -0.7), (3.3, -0.3), (3.3, 0.5), (2.9, 0.9))], "white", hat)
    path = [(-2.6, 0, 9.3), (-1.0, 0, 11.0), (1.0, -0.1, 11.9), (3.1, -0.3, 11.6), (4.7, -0.5, 10.2), (5.4, -0.6, 8.4)]
    m.tube(path, [2.8, 2.45, 1.95, 1.45, 0.95, 0.4], ["cap", "cap_dark", "cap", "cap_dark", "cap"], 16)
    m.ball(5.5, -0.6, 7.6, 1.15, color="white", n=14, m=8)

BUILD = {"SunFace": sun_face, "SunRays": sun_rays, "SleepyMoon": moon}
if __name__ == "__main__":
    for name, make in BUILD.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        m = Model(name); make(m); ob = m.finish(); bpy.context.view_layer.objects.active = ob; ob.select_set(True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, name + ".blend"), compress=True)
        bpy.ops.export_scene.fbx(filepath=os.path.join(HERE, name + ".fbx"), use_selection=True, object_types={"MESH"}, path_mode="COPY", embed_textures=True, mesh_smooth_type="FACE", add_leaf_bones=False)
        if os.path.exists(os.path.join(HERE, name + ".blend1")): os.remove(os.path.join(HERE, name + ".blend1"))
