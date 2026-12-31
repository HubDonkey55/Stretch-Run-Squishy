# 축제 마을 장면(FestivalBerry.blend)에서 깃발 줄과 화분을 떼어내 게임용 FBX로 만듭니다.
# 실행: python assets/blender/Festival/export_lobby.py  (bpy 필요) -> Lobby/*.fbx. 그다음 export_to_game.py를 돌립니다.
# 나무, 가로등, 바닥처럼 단순한 도형은 모델 없이 build_world.py가 같은 자리와 색으로 놓습니다.
import bpy, os, re
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(HERE, "Lobby"); os.makedirs(OUT, exist_ok=True)

def middle(o):
    b = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return Vector([(min(p[i] for p in b) + max(p[i] for p in b)) / 2 for i in range(3)])
def make(name, pick, origin, faces=None):
    """pick에 맞는 물체를 하나로 합치고, origin이 바닥 가운데가 되게 옮겨 저장합니다. faces: 공을 이만큼의 면으로 줄임"""
    bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, "Berry", "FestivalBerry.blend"))
    dg = bpy.context.evaluated_depsgraph_get(); verts, polys, cols = [], [], []
    for o in list(bpy.data.objects):
        if o.type != "MESH" or not pick(re.sub(r"\.\d+$", "", o.name), middle(o)): continue
        if faces:
            n = len(o.data.polygons)
            if n > faces: m = o.modifiers.new("d", "DECIMATE"); m.ratio = faces / n; dg.update()
        me = o.evaluated_get(dg).to_mesh(); at = len(verts)
        verts += [o.matrix_world @ v.co - Vector(origin) for v in me.vertices]
        hexa = o.data.materials[0].name[:6]; c = tuple(int(hexa[i:i + 2], 16) for i in (0, 2, 4))  # 재질 이름이 색입니다
        polys += [tuple(at + i for i in p.vertices) for p in me.polygons]; cols += [c] * len(me.polygons)
    assert polys, name
    kinds = sorted(set(cols)); W = 64
    bpy.ops.wm.read_factory_settings(use_empty=True)
    img = bpy.data.images.new("FestivalPalette", W, 4); px = [1.0] * (W * 16)
    for i, c in enumerate(kinds):
        for x in range(4):
            for y in range(4):
                k = (y * W + i * 4 + x) * 4; px[k:k + 3] = [v / 255 for v in c]
    img.pixels = px; img.filepath_raw = os.path.join(OUT, name + "_Palette.png"); img.file_format = "PNG"; img.save()
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], polys); uv = me.uv_layers.new()
    for p, c in zip(me.polygons, cols):
        for l in p.loop_indices: uv.data[l].uv = ((kinds.index(c) * 4 + 2) / W, 0.5)
    mat = bpy.data.materials.new("Festival"); mat.use_nodes = True; nt = mat.node_tree; t = nt.nodes.new("ShaderNodeTexImage"); t.image = img
    nt.links.new(t.outputs[0], nt.nodes["Principled BSDF"].inputs[0]); me.materials.append(mat)
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob); ob.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, name + ".fbx"), use_selection=True, path_mode="COPY", embed_textures=True, object_types={"MESH"})
    os.remove(img.filepath_raw)
    print(name, "면", len(polys), "색", len(kinds))

near = lambda a, b, d: abs(a - b) < d
make("FestBunting", lambda n, p: n in ("Peg", "Strut", "Bunting") and -118 < p.x < -79 and near(p.y, -69, 1.5), (-98.5, -69, 0))
make("FestParty", lambda n, p: n in ("Post", "Strut", "Party") and near(p.y, -253, 1.2) and abs(p.x) < 65 and p.z < 16, (0, -253, 0))
make("FestPot", lambda n, p: n in ("P1 Pot", "P1 Leaf") and near(p.x, -54, 2.5) and near(p.y, -87, 2.5), (-54, -87, 0), faces=60)
