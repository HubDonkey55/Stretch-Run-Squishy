# 1구역 모델들이 함께 쓰는 제작 도구. make_bakery_set.py가 불러 씁니다.
# 규칙: 1단위 = 1스터드, 바닥 가운데가 원점, 앞면은 -Y, 모든 조각은 닫힌 모양, 메시 하나 + 재질 하나.
import bpy, bmesh, math
from mathutils import Matrix, Vector

TAU = math.tau
# 색은 앞서 만든 벽·기둥·진열장과 같은 값을 씁니다.
# tint, tint_dark, tint_light는 게임에서 등급 색으로 바뀌는 자리입니다(ModelKit.luau).
COLORS = {
    "wall": (222, 186, 194), "pink": (218, 160, 178), "pink_deep": (196, 134, 154), "frost": (228, 165, 185),
    "cream": (246, 236, 222), "icing": (250, 241, 230), "stripe": (240, 224, 206), "white": (255, 252, 246),
    "choco": (80, 57, 50), "milk_choco": (142, 100, 78), "wafer": (176, 136, 100), "wood_dark": (146, 108, 78),
    "crust": (206, 156, 100), "crust_dark": (180, 128, 80), "dough": (230, 202, 150), "cookie": (214, 176, 130),
    "berry": (196, 84, 96), "seed": (240, 214, 160), "leaf": (132, 168, 118), "leaf_dark": (108, 146, 98),
    "mint": (168, 208, 188), "glow": (255, 236, 194), "gold": (222, 190, 118), "dark": (74, 54, 50),
    "ink": (53, 23, 45), "tongue": (228, 150, 165),
    "dog": (190, 150, 114), "dog_dark": (124, 90, 70), "dog_light": (240, 222, 198), "navy": (92, 110, 150), "navy_dark": (68, 84, 122),
    "mole": (138, 114, 102), "mole_dark": (108, 88, 80), "mole_skin": (232, 190, 185), "sack": (232, 214, 188), "sack_fold": (212, 190, 162),
    "cat": (236, 208, 170), "cat_dark": (206, 162, 120), "cat_light": (252, 244, 232), "mask": (112, 82, 74),
    "tint": (255, 0, 255), "tint_dark": (200, 0, 200), "tint_light": (128, 0, 128),
    "sun": (252, 214, 122), "sun_light": (255, 232, 164), "sun_deep": (244, 180, 108), "moon": (212, 215, 226), "moon_deep": (184, 188, 204), "crater": (160, 164, 184), "cap": (158, 164, 214), "cap_dark": (126, 132, 190), "blush": (240, 160, 160),
}
NAMES = list(COLORS); CELL, GRID = 8, 8
assert len(NAMES) <= GRID * GRID
PALETTE = "BakerySet_Palette"
# Blender 화면에서만 쓰는 예시 색(희귀 등급 연두). 파일로 내보내는 색은 위의 자리 표시 색입니다.
PREVIEW = {"tint": (158, 208, 150), "tint_dark": (126, 176, 120), "tint_light": (212, 236, 206)}

def palette(name=PALETTE, override=None):
    img = bpy.data.images.get(name)
    if not img:
        img = bpy.data.images.new(name, CELL * GRID, CELL * GRID); px = [1.0] * (CELL * GRID) ** 2 * 4
        for y in range(CELL * GRID):
            for x in range(CELL * GRID):
                i = (y // CELL) * GRID + x // CELL
                if i < len(NAMES):
                    k = (y * CELL * GRID + x) * 4; c = (override or {}).get(NAMES[i], COLORS[NAMES[i]]); px[k:k + 3] = [v / 255 for v in c]
        img.pixels = px; img.pack()
    return img

def material(name="BakerySet_Mat", image=PALETTE, override=None):
    mat = bpy.data.materials.get(name)
    if not mat:
        mat = bpy.data.materials.new(name); mat.use_nodes = True
        bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bsdf.inputs["Roughness"].default_value = 0.8
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage"); tex.image = palette(image, override); tex.interpolation = "Closest"
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat

def move(x=0, y=0, z=0, rx=0, ry=0, rz=0, s=1):
    """위치와 회전(도), 크기를 한 번에."""
    r = math.radians
    m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(r(rz), 4, "Z") @ Matrix.Rotation(r(ry), 4, "Y") @ Matrix.Rotation(r(rx), 4, "X")
    return m @ (Matrix.Scale(s, 4) if isinstance(s, (int, float)) else Matrix.Diagonal((*s, 1)))

def oval(rx, ry, z, n=12, e=2.0, cx=0.0, cy=0.0, wave=0.0, k=0, turn=0.0, dz=None):
    """둘레 고리. e가 클수록 네모나고, wave/k는 물결의 세기와 개수, dz(각도)는 높이를 바꾼다."""
    out = []
    for i in range(n):
        a = TAU * i / n + turn
        r = (abs(math.cos(a) / rx) ** e + abs(math.sin(a) / ry) ** e) ** (-1 / e)
        if k: r *= 1 + wave * math.cos(k * a)
        out.append((cx + r * math.cos(a), cy + r * math.sin(a), z + (dz(a) if dz else 0)))
    return out

class Model:
    def __init__(self, name):
        self.name, self.bm = name, bmesh.new(); self.uv = self.bm.loops.layers.uv.new("UVMap"); self.at = Matrix()
    def face(self, verts, color):
        f = self.bm.faces.new(verts); i = NAMES.index(color)
        for loop in f.loops: loop[self.uv].uv = ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)
    def stack(self, rings, color, at=Matrix()):
        """점 개수가 같은 고리들을 잇고 양 끝을 막는다. color: 이름, 층별 목록, 또는 함수(층, 칸)."""
        pick = color if callable(color) else (lambda l, j: color[l]) if isinstance(color, (list, tuple)) else (lambda l, j: color)
        m = self.at @ at
        v = [[self.bm.verts.new(m @ Vector(p)) for p in ring] for ring in rings]; n = len(v[0])
        for l, (a, b) in enumerate(zip(v, v[1:])):
            for j in range(n): self.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), pick(l, j))
        self.face(v[0][::-1], pick(0, 0)); self.face(v[-1], pick(len(v) - 2, 0))
    def lathe(self, profile, color, n=12, at=Matrix(), **kw):  # profile: (반지름, 높이) 아래에서 위로
        self.stack([oval(r, r, z, n, **kw) for r, z in profile], color, at)
    def ball(self, x, y, z, rx, ry=None, rz=None, color="cream", n=10, m=6, at=Matrix(), rot=None):
        ry = rx if ry is None else ry; rz = rx if rz is None else rz
        t = at @ move(x, y, z, *(rot or (0, 0, 0)))
        cut = 0.32 / m  # 양 끝은 작은 고리로 막는다
        ts = [-0.5 + cut] + [-0.5 + (i + 0.5) / m for i in range(1, m - 1)] + [0.5 - cut]
        if m <= 4: ts = [-0.42, -0.2, 0.2, 0.42]
        self.stack([oval(rx * math.cos(math.pi * q), ry * math.cos(math.pi * q), rz * math.sin(math.pi * q), n) for q in ts], color, t)
    def box(self, x, y, z, sx, sy, sz, color, c=0.0, at=Matrix(), rot=None):  # z는 바닥 높이, c는 모서리 깎기
        t = at @ move(x, y, z, *(rot or (0, 0, 0)))
        if not c:
            q = [(-sx / 2, -sy / 2), (sx / 2, -sy / 2), (sx / 2, sy / 2), (-sx / 2, sy / 2)]
            return self.stack([[(a, b, h) for a, b in q] for h in (0, sz)], color, t)
        def ring(d, h):
            a, b = sx / 2 - d, sy / 2 - d
            return [(-a + c, -b, h), (a - c, -b, h), (a, -b + c, h), (a, b - c, h), (a - c, b, h), (-a + c, b, h), (-a, b - c, h), (-a, -b + c, h)]
        d = c * 0.6
        self.stack([ring(d, 0), ring(0, d), ring(0, sz - d), ring(d, sz)], color, t)
    def plate(self, outline, y0, y1, color, at=Matrix(), edge=0.0, rim=None):
        """앞에서 본 외곽선(x, z)에 두께를 준 판. edge는 앞 모서리 깎기, rim은 옆면 색."""
        cx = sum(p[0] for p in outline) / len(outline); cz = sum(p[1] for p in outline) / len(outline)
        def ring(y, d):
            out = []
            for x, z in outline:
                l = math.hypot(x - cx, z - cz) or 1; out.append((x - (x - cx) / l * d, y, z - (z - cz) / l * d))
            return out
        rings = [ring(y0, edge), ring(y0 + edge, 0), ring(y1, 0)] if edge else [ring(y0, 0), ring(y1, 0)]
        t = self.at @ at; v = [[self.bm.verts.new(t @ Vector(p)) for p in r] for r in rings]; n = len(outline)
        for a, b in zip(v, v[1:]):
            for j in range(n): self.face((a[j], a[(j + 1) % n], b[(j + 1) % n], b[j]), rim or color)
        self.face(v[0][::-1], color); self.face(v[-1], color)
    def tube(self, path, r, color, n=6, at=Matrix()):
        """점들을 잇는 관. r은 하나 또는 점마다."""
        p = [Vector(q) for q in path]; r = r if isinstance(r, (list, tuple)) else [r] * len(p); rings, up = [], None
        for i, q in enumerate(p):
            d = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
            if up is None: up = d.orthogonal().normalized()
            up = (up - d * up.dot(d)).normalized(); side = d.cross(up)
            rings.append([q + (up * math.cos(TAU * j / n) + side * math.sin(TAU * j / n)) * r[i] for j in range(n)])
        self.stack(rings, color, at)
    def candy(self, x, y, z0, z1, r, colors=("cream", "pink"), n=8, seg=8, turns=1.0):
        """막대사탕 기둥: 두 색이 비스듬히 감긴다."""
        rings = [oval(r, r, z0 + (z1 - z0) * i / seg, n, turn=TAU * turns * i / seg) for i in range(seg + 1)]
        half = n // 4 or 1
        self.stack(rings, lambda l, j: colors[(j // half) % 2], move(x, y))
    def drip(self, rx, ry, z, h, drops, n=24, e=2.0, color="icing", top=0.0, amp=0.5, thick=0.25, at=Matrix(), seed=0):
        """윗면을 덮고 옆으로 흘러내린 아이싱. z는 윗면 높이, h는 흘러내린 길이, top은 가운데 솟음."""
        def low(a): return -h * (0.55 + amp * (0.5 + 0.5 * math.cos(drops * a + seed)) * (0.75 + 0.25 * math.sin(2 * a + seed)))
        o = lambda d, zz, f=None: oval(rx + d, ry + d, zz, n, e, dz=f)
        self.stack([o(-0.35, z - h * 0.2), o(0.0, z, lambda a: low(a) + 0.02), o(thick, z, lambda a: low(a) + 0.12), o(thick, z - 0.12), o(-0.25, z + thick),
                    oval(rx * 0.55, ry * 0.55, z + thick + top * 0.7, n, e), oval(rx * 0.12, ry * 0.12, z + thick + top, n, e)], color, at)
    def swirl(self, x, y, z, r, color="icing", layers=3, n=10, at=Matrix(), h=None):  # 짜 올린 크림
        h = h or r * 1.5; prof = []
        for i in range(layers):
            a, b = 1 - i / layers, 1 - (i + 1) / layers
            prof += [(r * (a * 0.86 + 0.06), z + h * i / layers), (r * (a + 0.02), z + h * (i + 0.42) / layers)]
        prof.append((r * 0.07, z + h))
        self.stack([oval(q, q, zz, n, wave=0.07, k=n // 2, turn=i * 0.3) for i, (q, zz) in enumerate(prof)], color, at @ move(x, y))
    def cherry(self, x, y, z, r=0.5, at=Matrix()):
        self.ball(x, y, z + r * 0.9, r, color="berry", n=8, m=5, at=at)
        self.tube([(x, y, z + r * 1.6), (x + r * 0.3, y, z + r * 2.4), (x + r * 0.9, y, z + r * 3)], r * 0.12, "milk_choco", 4, at)
    def strawberry(self, x, y, z, r=0.6, at=Matrix(), rot=None):  # z는 바닥, 꼭지가 위
        t = at @ move(x, y, z, *(rot or (0, 0, 0)))
        self.lathe([(r * 0.2, 0), (r * 0.72, r * 0.5), (r, r * 1.3), (r * 0.8, r * 1.8), (r * 0.3, r * 2)], "berry", 8, t)
        self.stack([oval(r * 0.95, r * 0.95, r * 1.86, 10, wave=0.35, k=5), oval(r * 0.9, r * 0.9, r * 2.0, 10, wave=0.35, k=5), oval(r * 0.12, r * 0.12, r * 2.25, 10)], "leaf", t)
    def finish(self, location=(0, 0, 0), collection=None):  # self.smooth: 이 각도(도)보다 완만한 모서리는 부드럽게 보인다
        bm = self.bm; bm.normal_update(); bmesh.ops.triangulate(bm, faces=bm.faces[:]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        self.open = sum(1 for e in bm.edges if len(e.link_faces) != 2)
        me = bpy.data.meshes.get(self.name)
        if me: bpy.data.meshes.remove(me)
        me = bpy.data.meshes.new(self.name); bm.to_mesh(me); bm.free()
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(getattr(self, "smooth", 40)))
        ob = bpy.data.objects.new(self.name, me); (collection or bpy.context.scene.collection).objects.link(ob); ob.location = location
        me.materials.append(material())
        lo = [min(v.co[i] for v in me.vertices) for i in range(3)]; hi = [max(v.co[i] for v in me.vertices) for i in range(3)]
        print(f"{self.name:16s} 삼각형 {len(me.polygons):5d}  열린 모서리 {self.open}  크기 {' x '.join(f'{b - a:.2f}' for a, b in zip(lo, hi))}  바닥 {lo[2]:.2f}  x중심 {(lo[0] + hi[0]) / 2:.2f}")
        return ob

# 자주 쓰는 외곽선 (x, z)
def heart(s=1.0, cx=0.0, cz=0.0):
    p = [(0, -0.95), (0.6, -0.4), (1.0, 0.15), (0.95, 0.6), (0.55, 0.85), (0.18, 0.75), (0, 0.5), (-0.18, 0.75), (-0.55, 0.85), (-0.95, 0.6), (-1.0, 0.15), (-0.6, -0.4)]
    return [(cx + x * s, cz + z * s) for x, z in p]
def disc(r, cx=0.0, cz=0.0, n=12, wave=0.0, k=0):
    return [(cx + x, cz + z) for x, z, _ in oval(r, r, 0, n, wave=wave, k=k)]
def arch(w, h, n=8, e=2.0, foot=0.0):
    """바닥이 평평한 아치 외곽선. foot은 곧게 올라가는 높이."""
    pts = [(-w / 2, 0)] + ([(-w / 2, foot)] if foot else [])
    for i in range(0 if not foot else 1, n + 1):
        a = math.pi - math.pi * i / n; c, s = math.cos(a), math.sin(a)
        q = (w / 2 * math.copysign(abs(c) ** (2 / e), c), foot + (h - foot) * abs(s) ** (2 / e))
        if i == 0 or (i == n and not foot): continue
        pts.append(q)
    return pts + [(w / 2, 0)]
def bone(s=1.0, cx=0.0, cz=0.0):
    p = [(-1.0, -0.3), (1.0, -0.3), (1.25, -0.62), (1.7, -0.6), (1.85, -0.22), (1.65, 0), (1.85, 0.22), (1.7, 0.6), (1.25, 0.62), (1.0, 0.3),
         (-1.0, 0.3), (-1.25, 0.62), (-1.7, 0.6), (-1.85, 0.22), (-1.65, 0), (-1.85, -0.22), (-1.7, -0.6), (-1.25, -0.62)]
    return [(cx + x * s, cz + z * s) for x, z in p]
