# 1구역을 게임과 똑같은 배치로 Blender에 띄웁니다. build_world.py가 만든 default.project.json을 읽습니다.
# 보는 용도입니다. 다른 물체(Cube, Light, Camera 등)는 건드리지 않고 "BakeryWorld" 컬렉션만 새로 만듭니다.
import bpy, json, math, os
from mathutils import Matrix, Vector
HERE = globals().get("KIT_DIR") or os.path.dirname(os.path.abspath(__file__)); KIT_DIR = HERE
exec(compile(open(os.path.join(HERE, "make_bakery_set.py"), encoding="utf-8").read(), "make_bakery_set.py", "exec"))
OFFSET = Vector((0, -20, 0)); WATT_PER_LUX = 9.0  # Blender 점광은 와트라서 게임의 Lux 값에 이 수를 곱한다
RARITY = {"일반": (236, 234, 230), "희귀": (170, 214, 150), "초희귀": (143, 186, 226), "전설": (184, 154, 220), "신화": (232, 206, 120)}

def fresh(name):
    c = bpy.data.collections.get(name)
    if c:
        for o in list(c.objects): bpy.data.objects.remove(o, do_unlink=True)
    else: c = bpy.data.collections.new(name)
    if c.name not in bpy.context.scene.collection.children: bpy.context.scene.collection.children.link(c)
    return c
world = fresh("BakeryWorld"); meshes = {}
def mesh_of(kind):
    if kind not in meshes:
        if kind in BUILD:
            o = build(kind, collection=world); meshes[kind] = o.data; bpy.data.objects.remove(o)
        else:
            with bpy.data.libraries.load(os.path.join(HERE, kind + ".blend")) as (src, dst): dst.meshes = [m for m in src.meshes if m.startswith(kind)][:1]
            meshes[kind] = dst.meshes[0]
    return meshes[kind]
def put(name, data, matrix):
    o = bpy.data.objects.new(name, data); world.objects.link(o); o.matrix_world = Matrix.Translation(OFFSET) @ matrix; return o
T = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender -> 로블록스 (자기 자신이 역행렬이 아니므로 전치를 쓴다)
def frame(cf, down=0.0):
    R = Matrix((cf[3:6], cf[6:9], cf[9:12])); p = Vector(cf[:3]) - R @ Vector((0, down, 0))
    return Matrix.Translation(T.transposed() @ p) @ (T.transposed() @ R @ T).to_4x4()

zone = json.load(open(os.path.join(HERE, "..", "..", "default.project.json"), encoding="utf-8"))["tree"]["Workspace"]["World"]["Zone1"]
tints = {n: material("BakerySet_Tint_" + n, "BakerySet_Tint_" + n, {"tint": c, "tint_dark": tuple(v * 0.82 for v in c), "tint_light": tuple(v * 0.4 + 153 for v in c)}) for n, c in RARITY.items()}
def tinted(kind, rarity):
    m = mesh_of(kind).copy(); m.materials[0] = tints[rarity]; return m
guards = {"Den": "MonsterMole", "Den2": "MonsterCat", "Den3": "MonsterDog"}; shown = {"Nest1": "희귀", "Nest2": "초희귀", "Nest3": "신화"}
for name, d in zone.items():
    if not isinstance(d, dict) or "$properties" not in d: continue
    p, a = d["$properties"], d.get("$attributes", {}); cf = p["CFrame"]
    if "Model" in a:
        s = [a["Scale" + k]["Float64"] for k in "XYZ"]
        put(name, mesh_of(a["Model"]["String"]), frame(cf, p["Size"][1] / 2) @ Matrix.Diagonal((s[0], s[2], s[1], 1)))
    if "Light" in d:
        l = bpy.data.lights.new(name, "POINT"); l.energy = d["Light"]["$attributes"]["Lux"]["Float64"] * WATT_PER_LUX; l.color = d["Light"]["$properties"]["Color"]
        l.shadow_soft_size = 1.2; l.use_shadow = False; put(name, l, frame(cf))
    if name in guards:
        o = put(guards[name], mesh_of(guards[name]), frame([cf[0], 1.05, cf[2]] + cf[3:])); add_eyes(o, world)
    if name in shown:
        c = frame([cf[0], 0, cf[2]] + cf[3:])
        for kind, h in (("NestRing", 2.3), ("MallangiBox", 3.05), ("MallangiLid", 6.4)): put(name + "_" + kind, tinted(kind, shown[name]), Matrix.Translation((0, 0, h)) @ c)
# 바닥: 이미 만들어 둔 심리스 타일 그림을 깔아 보여주기만 한다
me = bpy.data.meshes.new("Zone1_Floor"); W, L = 81, 255; me.from_pydata([(-W, 0, 0), (-W, -L, 0), (W, -L, 0), (W, 0, 0)], [], [(0, 1, 2, 3)])
uv = me.uv_layers.new(name="UVMap")
for i, l in enumerate(me.loops): v = me.vertices[l.vertex_index].co; uv.data[i].uv = (v.x / 32, v.y / 32)
mat = bpy.data.materials.get("Zone1_Floor_Mat")
if not mat:
    mat = bpy.data.materials.new("Zone1_Floor_Mat"); mat.use_nodes = True; tx = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tx.image = bpy.data.images.load(os.path.join(HERE, "..", "textures", "world1_seamless_tile.png"), check_existing=True)
    bs = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = 0.9; mat.node_tree.links.new(tx.outputs["Color"], bs.inputs["Base Color"])
me.materials.append(mat); put("Zone1_Floor", me, Matrix())
for name, watt, color, aim, shadow in (("AfternoonSun", 3.4, (1.0, 0.91, 0.8), (0.4, -0.55, -0.85), True), ("SkyFill", 1.5, (0.93, 0.93, 1.0), (-0.3, 0.6, -0.7), False), ("SkyFill2", 1.1, (1.0, 0.95, 0.95), (0.1, -1.0, -0.15), False)):
    sun = bpy.data.lights.new(name, "SUN"); sun.energy, sun.color, sun.angle, sun.use_shadow = watt, color, 0.05, shadow  # 채움빛은 게임의 주변광 역할
    put(name, sun, Vector(aim).to_track_quat("-Z", "Y").to_matrix().to_4x4())
print("물체", len(world.objects), "삼각형", sum(len(o.data.polygons) for o in world.objects if o.type == "MESH"))
