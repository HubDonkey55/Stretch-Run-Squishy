# HUD 아이콘(코인, 가게, 말랑이)을 Blender로 그립니다. bpy가 설치된 python으로 실행:
#   python assets/ui/render_icons.py 출력폴더 [coin shop squishy]
import bpy, math, os, sys
from mathutils import Vector
OUT = sys.argv[1]; R = math.radians

def lin(h): return [((int(h[i:i + 2], 16) / 255 + 0.055) / 1.055) ** 2.4 for i in (1, 3, 5)] + [1]
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.use_denoising = True
    sc.render.film_transparent = True; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x = sc.render.resolution_y = 512
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (1, 0.96, 0.94, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    for loc, e, size in (((-4, -6, 7), 520, 4), ((6, -4, 2), 130, 5), ((0, 5, 6), 260, 3)):
        l = bpy.data.lights.new("l", "AREA"); l.energy, l.size = e, size; o = bpy.data.objects.new("l", l); o.location = loc
        o.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(o)
    c = bpy.data.cameras.new("c"); c.type = "ORTHO"; co = bpy.data.objects.new("c", c); sc.collection.objects.link(co); sc.camera = co; return c, co
MATS = {}
def mat(h, rough=0.28):
    m = bpy.data.materials.new(h); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = lin(h); b.inputs["Roughness"].default_value = rough
    b.inputs["Coat Weight"].default_value = 0.5; b.inputs["Coat Roughness"].default_value = 0.12; return m
def done(ob, color, bevel=0.0, rough=0.28):
    ob.data.materials.append(mat(color, rough))
    if bevel: b = ob.modifiers.new("b", "BEVEL"); b.width, b.segments = bevel, 6
    for p in ob.data.polygons: p.use_smooth = True
    if bevel: ob.modifiers.new("n", "WEIGHTED_NORMAL")
    return ob
def ball(loc, size, color, rot=(0, 0, 0), rough=0.28):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1, location=loc, rotation=rot); o = bpy.context.object; o.scale = size; return done(o, color, 0, rough)
def box(loc, size, color, bevel=0.06, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot); o = bpy.context.object; o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); return done(o, color, bevel)
def disc(loc, r, d, color, bevel=0.06, rot=(math.pi / 2, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=72, radius=r, depth=d, location=loc, rotation=rot); return done(bpy.context.object, color, bevel)
def mochi(x, y, z, s, body="#F49DB6", ink="#35172D"):  # 말랑이: 앞은 -Y
    ball((x, y, z), (1.12 * s, 0.98 * s, 0.94 * s), body, rough=0.33)
    for q in (-1, 1):
        ball((x + q * 0.38 * s, y - 0.92 * s, z + 0.08 * s), (0.13 * s, 0.07 * s, 0.19 * s), ink, (0, 0, R(q * 20)), 0.15)
        ball((x + q * 0.38 * s - 0.04 * s, y - 1.0 * s, z + 0.16 * s), (0.05 * s, 0.03 * s, 0.065 * s), "#FFFFFF")
        ball((x + q * 0.66 * s, y - 0.76 * s, z - 0.16 * s), (0.17 * s, 0.06 * s, 0.1 * s), "#EC6F92", (0, 0, R(q * 38)))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.1 * s, minor_radius=0.032 * s, location=(x, y - 0.97 * s, z - 0.08 * s), rotation=(math.pi / 2, 0, 0)); o = bpy.context.object; done(o, ink)
    for v in o.data.vertices: v.co.y = min(v.co.y, 0.0)  # 아래 반원만 남겨 웃는 입

def coin():
    c, co = reset(); c.ortho_scale = 2.75; co.location = (2.6, -8, 2.0); co.rotation_euler = (-co.location).to_track_quat("-Z", "Y").to_euler()
    disc((0, 0, 0), 1.18, 0.42, "#F2B33D", 0.12); disc((0, -0.2, 0), 0.92, 0.08, "#E09A2B", 0.03); disc((0, -0.2, 0), 0.86, 0.12, "#FFD562", 0.04)
    ball((0, -0.26, 0.0), (0.56, 0.16, 0.47), "#FFE79A")  # 말랑이 무늬
    for q in (-1, 1): ball((q * 0.19, -0.41, 0.05), (0.07, 0.04, 0.1), "#A8671C")
def shop():
    c, co = reset(); c.ortho_scale = 3.75; co.location = (3.4, -9, 3.6); co.rotation_euler = (Vector((0, 0, 0.08)) - co.location).to_track_quat("-Z", "Y").to_euler()
    box((0, 0, -0.95), (2.5, 1.3, 0.95), "#C98B57", 0.1); box((0, -0.05, -0.42), (2.75, 1.55, 0.2), "#F4D3A2", 0.08)
    for x in (-0.62, 0, 0.62): box((x, -0.67, -0.97), (0.52, 0.06, 0.66), "#E3AE78", 0.05)
    for x in (-1.12, 1.12): box((x, 0.1, 0.3), (0.16, 0.16, 1.5), "#A56C41", 0.05)
    for i in range(5):  # 줄무늬 차양: 앞으로 처진 둥근 자락
        x = -1.16 + i * 0.58; col = "#F0708F" if i % 2 == 0 else "#FFF7EC"
        box((x, -0.18, 1.12), (0.585, 1.75, 0.2), col, 0.05, (R(20), 0, 0)); disc((x, -1.02, 0.74), 0.29, 0.13, col, 0.05)
    box((0, 0.62, 1.42), (3.0, 0.2, 0.2), "#FFF7EC", 0.08)
    mochi(-0.45, -0.25, 0.02, 0.42); mochi(0.5, -0.25, -0.02, 0.37, "#9FD9BC")
def squishy():
    c, co = reset(); c.ortho_scale = 2.7; co.location = (1.6, -8, 1.7); co.rotation_euler = (Vector((0, 0, 0.1)) - co.location).to_track_quat("-Z", "Y").to_euler()
    mochi(0, 0, 0, 1.08)
    ball((0.02, 0, 1.08), (0.05, 0.05, 0.16), "#6E9C5C"); ball((-0.2, 0, 1.2), (0.24, 0.12, 0.1), "#8CCB7B", (0, R(24), 0)); ball((0.24, 0, 1.22), (0.26, 0.12, 0.1), "#A5DB90", (0, R(-24), 0))
for n in sys.argv[2:] or ("coin", "shop", "squishy"):
    globals()[n](); bpy.context.scene.render.filepath = os.path.join(OUT, n + "_raw.png"); bpy.ops.render.render(write_still=True)
