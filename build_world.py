import json, math
from build_ui import ui
from version import VERSION, GAME_FILE

# ── 디자인 규칙 (깨짐 방지) ─────────────────────────────────────────────
# 1) 스냅: 모든 위치·크기는 0.5 스터드 배수로 맞춘다. 임의 소수 금지.
# 2) 겹침: 면이 맞닿는 장식은 EPS(0.06) 이상 띄우거나 0.3 이상 파묻는다.
#    같은 평면에 두 면이 겹치면 z-fighting으로 깜빡인다.
# 3) 스케일: 기둥 폭 5, 벽 두께 6, 타일 15/17, 간판 높이 8~11로 통일.
# 4) 색: V7.1 파스텔 유지. 바닥은 명도를 낮춰 하얗게 날아가지 않게 하고
#    체커 두 색의 명도 차이를 8% 이상 둬서 패턴이 읽히게 한다.
# 5) 이름: 서버는 Nest1~3, Den/Den2/Den3 정확한 이름만 읽는다.
#    장식은 House*/Cushion* 로 짓는다. DenMat처럼 접두사가 겹치면
#    몬스터 종류 번호가 밀려 경비견이 안 나오는 버그가 있었다.
SNAP, EPS = 0.5, 0.06

def P(size, pos, color, mat="SmoothPlastic", attrs=None, **kw):
    d = {"$className": kw.pop("cls", "Part"), "$properties": {"Anchored": True, "Size": size,
         "CFrame": pos + [1, 0, 0, 0, 1, 0, 0, 0, 1], "Color": [round(c / 255, 4) for c in color],
         "Material": mat, "TopSurface": "Smooth", "BottomSurface": "Smooth", **kw}}
    if attrs: d["$attributes"] = {k: ({"String": v} if isinstance(v, str) else {"Float64": v}) for k, v in attrs.items()}
    return d

def R(size, pos, color, ry, rz, mat="SmoothPlastic", **kw):  # 기울인 장식 (Y축 회전, Z축 기울기)
    d = P(size, pos, color, mat, **kw); a, b = math.radians(ry), math.radians(rz)
    ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    d["$properties"]["CFrame"] = pos + [round(v, 5) for v in (ca * cb, -ca * sb, sa, sb, cb, 0, -sa * cb, sa * sb, ca)]
    return d

def B(size, pos, color, mat="SmoothPlastic", **kw):  # 둥근 덩어리(잎·열매·등·장식구)
    d = P(size, pos, color, mat, **kw)
    d["Mesh"] = {"$className": "SpecialMesh", "$properties": {"MeshType": "Sphere"}}
    return d

def board_text(part, text, size, face, px=40):  # 판 표면에 직접 쓰는 글씨. 공중에 띄운 이름표와 달리 지붕이나 장식에 가려지지 않습니다. face: Back=+z, Front=-z. 글자는 최대 100픽셀이라 px(1스터드당 픽셀)를 줄이면 커집니다
    part["Text" + face] = {"$className": "SurfaceGui", "$properties": {"Face": face, "SizingMode": "FixedSize",
        "CanvasSize": [round(size[0] * px), round(size[1] * px)], "LightInfluence": 0, "MaxDistance": 260},
        "Label": {"$className": "TextLabel", "$properties": {"Position": {"UDim2": [[0.05, 0], [0.1, 0]]}, "Size": {"UDim2": [[0.9, 0], [0.8, 0]]},
            "BackgroundTransparency": 1, "FontFace": {"Font": {"family": "rbxassetid://12187361718", "weight": "ExtraBold", "style": "Normal"}}, "TextScaled": True, "TextColor3": [0.2078, 0.0902, 0.1765], "Text": text}}}

def shade(c, f): return tuple(max(0, min(255, int(v * f))) for v in c)
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

HALF, LOBBY_HALF, LOBBY_LEN, ZONE_LEN = 75, 150, 255, 255
WALL_H = 34
def border(size, pos): return P(size, pos, (255, 255, 255), Transparency=1, CastShadow=False)

# ── 심리스 바닥 타일 ────────────────────────────────────────────────────
# 외부 텍스처 없이 타일 파트 그리드로 패턴을 만든다. 타일 사이 0.4 틈으로
# 아래 줄눈(grout) 판이 비쳐 타일 경계가 읽히고, 체커가 전 구간에서
# 같은 위상으로 이어져 이음새가 생기지 않는다. 타일 수는 구역당 60~120개.
FLOOR_TEXTURE = 0  # 1구역 바닥 그림(assets/textures/world1_seamless_tile.png)을 로블록스에 올린 뒤 받은 번호. 0이면 지금의 단색 바닥
FLOOR_GRID = False  # 바닥 격자(체커) 무늬. V4 요청으로 끔. True로 바꾸면 타일 바닥이 다시 나옵니다.
def floor_tiles(f, prefix, cx, cz, w, l, tile, col_a, col_b, grout, top=0.0, mat="SmoothPlastic"):
    if not FLOOR_GRID:
        f[prefix + "Floor"] = P([w, 0.5, l], [cx, top - 0.25, cz], mix(col_a, col_b, 0.5), mat, CastShadow=False)
        return
    nx, nz = round(w / tile), round(l / tile)
    tw, tl = w / nx, l / nz
    f[prefix + "Grout"] = P([w, 0.5, l], [cx, top - 0.55, cz], grout, mat, CanCollide=False, CastShadow=False)
    for ix in range(nx):
        for iz in range(nz):
            x = cx - w / 2 + tw * (ix + 0.5); z = cz - l / 2 + tl * (iz + 0.5)
            f[f"{prefix}Tile{ix}_{iz}"] = P([tw - 0.4, 0.5, tl - 0.4], [x, top - 0.25, z],
                                            col_a if (ix + iz) % 2 == 0 else col_b, mat, CastShadow=False)

def road_strip(f, prefix, cz, l, w, col_a, col_b, edge, top=0.12):
    # 가운데 길: 진행 방향 타일 + 양옆 테두리 띠. 화살표로 방향 표시.
    nz = round(l / 15); tl = l / nz
    for iz in range(nz):
        z = cz - l / 2 + tl * (iz + 0.5)
        f[f"{prefix}{iz}"] = P([w, 0.24, tl - 0.4], [0, top - 0.12, z], col_a if iz % 2 == 0 else col_b,
                               CanCollide=False, CastShadow=False)
    for s, n in ((-1, "L"), (1, "R")):
        f[prefix + "Edge" + n] = P([1.5, 0.3, l], [s * (w / 2 + 0.75), top - 0.09, cz], edge,
                                   CanCollide=False, CastShadow=False)
    for k in range(4):  # 길 안내 화살표(납작한 셰브론 2개)
        z = cz - l / 2 + l * (k + 0.5) / 4
        for s in (-1, 1):
            f[f"{prefix}Arrow{k}{'L' if s < 0 else 'R'}"] = R([7, 0.18, 2], [s * 3, top + EPS, z], (250, 246, 238),
                                                              s * 40, 0, CanCollide=False, CastShadow=False)

# ── 나무 ────────────────────────────────────────────────────────────────
def tree(f, name, x, z, leaf, fruit, scale=1.0, trunk=(110, 88, 70)):
    s = scale
    f[name + "Mulch"] = B([9 * s, 0.6, 9 * s], [x, 0.3, z], shade(trunk, 0.75), "Ground", CanCollide=False)
    f[name + "Trunk0"] = P([3.4 * s, 5 * s, 3.4 * s], [x, 2.5 * s, z], trunk, "Wood")
    f[name + "Trunk1"] = P([2.6 * s, 4.5 * s, 2.6 * s], [x, 7 * s, z], shade(trunk, 1.08), "Wood")
    f[name + "Trunk2"] = P([1.8 * s, 4 * s, 1.8 * s], [x, 11 * s, z], shade(trunk, 1.16), "Wood")
    for j, (dx, dz, tilt) in enumerate(((-2.5, 0, 35), (2.5, 0.5, -35), (0, -2.5, 0))):
        f[f"{name}Branch{j}"] = R([1.2 * s, 6 * s, 1.2 * s], [x + dx * s, 12.5 * s, z + dz * s], trunk, 0, tilt, "Wood", CanCollide=False)
    blobs = [(0, 17.5, 0, 13), (-4.5, 15, 1, 9), (4.5, 15.5, -1, 9.5), (0.5, 14.5, 4.5, 8.5), (-1, 19.5, -3, 8)]
    for j, (dx, y, dz, d) in enumerate(blobs):
        f[f"{name}Leaf{j}"] = B([d * s, d * 0.82 * s, d * s], [x + dx * s, y * s, z + dz * s],
                                shade(leaf, 1.0 if j == 0 else 0.92 + 0.05 * j), "LeafyGrass", CanCollide=False)
    for j, (dx, y, dz) in enumerate(((-5, 14, -3), (5.5, 16, 2), (-2, 18.5, 4), (3, 13.5, -4.5), (0, 20.5, 1), (-6, 16.5, 2.5))):
        f[f"{name}Fruit{j}"] = B([1.6 * s] * 3, [x + dx * s, y * s, z + dz * s], fruit, CanCollide=False)

def bush(f, name, x, z, leaf, flower, scale=1.0):
    s = scale
    f[name + "Pot"] = P([4.5 * s, 2.5 * s, 4.5 * s], [x, 1.25 * s, z], (176, 138, 116), "WoodPlanks")
    f[name + "PotRim"] = P([5.2 * s, 0.8 * s, 5.2 * s], [x, 2.7 * s, z], (196, 156, 130), "WoodPlanks")
    for j, (dx, y, dz, d) in enumerate(((0, 5, 0, 6), (-2, 4.2, 1, 4.5), (2, 4.4, -1, 4.5))):
        f[f"{name}Leaf{j}"] = B([d * s, d * 0.8 * s, d * s], [x + dx * s, y * s, z + dz * s], leaf, "LeafyGrass", CanCollide=False)
    for j, (dx, y, dz) in enumerate(((-2.2, 5.8, -1.5), (1.8, 6.2, 1.2), (0, 6.8, -2), (2.6, 5, -2.2))):
        f[f"{name}Flower{j}"] = B([1.1 * s] * 3, [x + dx * s, y * s, z + dz * s], flower, CanCollide=False)


# ── Blender 모델 ────────────────────────────────────────────────────────
# 자리 표시 상자를 놓으면 src/client/Models.client.luau가 그 자리에 모델을 그립니다.
# 상자는 부딪히는 용도로 남고 보이지 않습니다. 모델을 못 그리면 상자가 대신 보입니다.
USE_MODELS = True  # False면 예전의 네모·공 모양으로 돌아갑니다.
def model(f, name, kind, x, z, box, face=0, scale=(1, 1, 1), color=(228, 190, 200)):
    """kind: assets/blender의 모델 이름, box: 부딪히는 상자 크기, face: 앞면이 보는 방향(0=바깥 -z, 180=집 쪽, -90=오른쪽, 90=왼쪽)"""
    f[name] = R(list(box), [x, box[1] / 2, z], color, face, 0, Transparency=1, CastShadow=False,
                attrs={"Model": kind, "ScaleX": scale[0], "ScaleY": scale[1], "ScaleZ": scale[2]})

def spot(f, name, kind, x, z, face=0, scale=(1, 1, 1)):  # 부딪히지 않는 모델 자리. 부딪힐 곳은 post로 따로 둡니다.
    model(f, name, kind, x, z, (1, 1, 1), face, scale); f[name]["$properties"]["CanCollide"] = False
def post(f, name, x, z, w, h):  # 보이지 않는 기둥(부딪히는 용도)
    f[name] = P([w, h, w], [x, h / 2, z], (255, 255, 255), Transparency=1, CastShadow=False)
def light(f, name, x, y, z, lux, reach, color=(255, 222, 170)):
    # 불빛. 밝기는 Lux 속성으로 조절합니다(400 = 밝기 1). 전체 밝기는 MallangiConfig의 LampPower. 그림자는 렉 때문에 끕니다.
    d = P([1, 1, 1], [x, y, z], color, Transparency=1, CastShadow=False, CanCollide=False, CanQuery=False, CanTouch=False)
    d["Light"] = {"$className": "PointLight", "$properties": {"Color": [round(c / 255, 4) for c in color], "Brightness": lux / 400, "Range": reach, "Shadows": False},
                  "$attributes": {"Lux": {"Float64": lux}}}
    f[name] = d
LAMP_LUX, OVEN_LUX = 140, 110
def lamp(f, name, x, z, s=1.0):  # 사탕 가로등 + 등 안의 불빛
    spot(f, name, "CandyLamp", x, z, 0, (s, s, s)); post(f, name + "Post", x, z, 1.6 * s, 16 * s); light(f, name + "Glow", x, 13 * s, z, LAMP_LUX, 30)
def awning_model(f, name, x, z, face=0, s=1.0):  # 차양: 천은 통과되고 기둥 네 개만 부딪힙니다
    spot(f, name, "BakeryAwning", x, z, face, (s, 1, 1)); a = math.radians(face)
    for q, (px, pz) in enumerate(((-14.2, -4.2), (14.2, -4.2), (-14.2, 4.4), (14.2, 4.4))):
        px *= s; post(f, f"{name}Pole{q}", round(x + px * math.cos(a) + pz * math.sin(a), 3), round(z - px * math.sin(a) + pz * math.cos(a), 3), 1, 14)
def oven_model(f, name, x, z, face=0):  # 오븐 + 입구 앞의 은은한 불빛
    model(f, name, "BakeryOven", x, z, (15, 12, 13), face); a = math.radians(face)
    light(f, name + "Glow", round(x - 7.5 * math.sin(a), 3), 5, round(z - 7.5 * math.cos(a), 3), OVEN_LUX, 14, (255, 190, 130))

# ── 베이커리 소품 (참고 릴스 결: 큰 간판·테마 구역·밝은 카툰) ──────────
def awning(f, name, x, z, w, c1=(228, 161, 182), c2=(250, 243, 230)):
    # 줄무늬 차양: 기울인 판을 번갈아 붙이고 앞단에 scallop 구슬
    n = max(4, round(w / 4))
    for i in range(n):
        xx = x - w / 2 + w * (i + 0.5) / n
        f[f"{name}Stripe{i}"] = R([w / n + 0.15, 0.5, 9], [xx, 15.5, z], c1 if i % 2 == 0 else c2, 0, 0)
        f[f"{name}Scallop{i}"] = B([w / n, 1.6, 1.6], [xx, 14.2, z - 4.5], c1 if i % 2 == 0 else c2, CanCollide=False)
    for q, sx in enumerate((-1, 1)):
        f[f"{name}Pole{q}"] = P([1, 15, 1], [x + sx * (w / 2 - 0.5), 7.5, z - 4], (150, 124, 100), "Wood")

def display_case(f, name, x, z, ry=0):
    # 유리 진열대 + 안에 빵·케이크 덩어리 (이름은 Bakery* 로 서버 이름과 안 겹침)
    f[name + "Counter"] = P([18, 4.5, 7], [x, 2.25, z], (196, 164, 132), "WoodPlanks")
    f[name + "CounterTop"] = P([19, 0.7, 8], [x, 4.85, z], (250, 243, 230))
    f[name + "Glass"] = P([17, 4.5, 6], [x, 7.4, z], (205, 230, 240), Transparency=0.45, CanCollide=False)
    f[name + "Shelf"] = P([16.5, 0.4, 5.5], [x, 7.2, z], (240, 232, 218), CanCollide=False)
    cols = [(231, 199, 160), (228, 161, 182), (250, 240, 220), (206, 175, 138), (240, 210, 170), (222, 190, 205)]
    for i in range(6):
        xx = x - 6.5 + i * 2.6
        f[f"{name}Bread{i}"] = B([2.3, 1.7, 2.3], [xx, 6.1 if i % 2 == 0 else 8.3, z], cols[i], CanCollide=False)
        f[f"{name}Cherry{i}"] = B([0.8, 0.8, 0.8], [xx, 7.2 if i % 2 == 0 else 9.4, z], (204, 122, 129), CanCollide=False)

def oven(f, name, x, z):
    f[name + "Body"] = P([14, 13, 10], [x, 6.5, z], (176, 150, 138), "Brick")
    f[name + "Mouth"] = P([9, 6.5, 1], [x, 5.2, z - 5.1], (74, 60, 56), CanCollide=False)
    f[name + "Glow"] = B([7.5, 3.5, 0.8], [x, 3.8, z - 5.3], (238, 178, 120), CanCollide=False)
    f[name + "Arch"] = B([11, 4, 1.2], [x, 9.6, z - 5.1], (196, 168, 152), "Brick", CanCollide=False)
    f[name + "Chimney"] = P([3.5, 9, 3.5], [x + 3.5, 17, z + 1], (164, 138, 126), "Brick")
    f[name + "Shelf"] = P([15, 0.8, 3.5], [x, 1.6, z - 6.2], (150, 124, 100), "WoodPlanks")
    for i in range(3):
        f[f"{name}Loaf{i}"] = B([3.2, 2, 2.4], [x - 4.5 + i * 4.5, 3, z - 6.2], (222, 190, 150), CanCollide=False)

def flour_sacks(f, name, x, z):
    for i, (dx, dz, y) in enumerate(((0, 0, 2.2), (5, 1, 2.2), (2.5, 0.5, 6.2))):
        f[f"{name}Sack{i}"] = B([6, 4.4, 5], [x + dx, y, z + dz], (244, 238, 226))
        f[f"{name}Tie{i}"] = B([2.2, 1.4, 2.2], [x + dx, y + 2.6, z + dz], (222, 205, 182), CanCollide=False)
        f[f"{name}Label{i}"] = P([3.4, 2, 0.4], [x + dx, y, z + dz - 2.6], (228, 190, 170), CanCollide=False)

def cake_stand(f, name, x, z, scale=1.0):
    s = scale
    f[name + "Pole"] = P([1.6 * s, 7 * s, 1.6 * s], [x, 3.5 * s, z], (240, 234, 222))
    f[name + "Plate"] = B([13 * s, 1.1 * s, 13 * s], [x, 7.4 * s, z], (250, 243, 230), CanCollide=False)
    f[name + "Cake"] = B([10.5 * s, 5.5 * s, 10.5 * s], [x, 10.6 * s, z], (246, 226, 232), CanCollide=False)
    f[name + "Icing"] = B([11 * s, 2.4 * s, 11 * s], [x, 13.2 * s, z], (228, 161, 182), CanCollide=False)
    for i in range(5):
        a = i / 5 * 6.283
        f[f"{name}Berry{i}"] = B([1.7 * s] * 3, [x + 3.6 * s * math.cos(a), 14.8 * s, z + 3.6 * s * math.sin(a)], (204, 122, 129), CanCollide=False)

W = {"$className": "Folder"}
# ── 로비 ────────────────────────────────────────────────────────────────
# 축제 마을(ChatGPT 구상, Codex 배치 시안: codex/festival-layout). 풀밭 위에 가운데 길, 양옆 상점가, 뒤쪽 산책로.
# Blender 시안의 (x, y, z)는 게임의 (x, z, -y)입니다. 단순한 도형은 여기서 바로 놓고, 깃발 줄과 화분만 모델입니다.
def hexc(h): return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
GRASS, WOOD_F, CREAM_F, MINT_F = hexc("ABD299"), hexc("CB9063"), hexc("FFF2CD"), hexc("65BFAA")
W["Lobby"] = P([LOBBY_HALF * 2, 4, LOBBY_LEN], [0, -2.3, LOBBY_LEN / 2], shade(GRASS, 0.92), "Grass")
lobby_floor = {"$className": "Folder"}
def mat_floor(name, x, z, w, l, top, color):  # 얇은 바닥. 부딪히지 않고 풀밭 위에 색만 칠합니다
    lobby_floor[name] = P([w, 0.2, l], [x, round(top - 0.1, 3), z], color, CanCollide=False, CastShadow=False)
lobby_floor["LobbyFloor"] = P([LOBBY_HALF * 2, 0.5, LOBBY_LEN], [0, -0.25, LOBBY_LEN / 2], GRASS, CastShadow=False)
mat_floor("Lane", 0, LOBBY_LEN / 2, 44, LOBBY_LEN, 0.1, hexc("ECB4B1"))
for s, n in ((-1, "L"), (1, "R")):
    mat_floor("Shoulder" + n, s * 17.5, LOBBY_LEN / 2, 9, LOBBY_LEN, 0.13, hexc("F4CBB1"))
    mat_floor("Promenade" + n, s * 39, 129, 34, 250, 0.08, hexc("F2DDB8"))
    for k in range(3): mat_floor(f"Delivery{n}{k}", s * 35, 44 + 78 * k, 26, 20, 0.11, hexc("F8E7C7"))
mat_floor("Boardwalk", 0, 242, 244, 19, 0.17, hexc("E8C79D"))
for s, n in ((-1, "L"), (1, "R")): mat_floor("Access" + n, s * 40, 247, 54, 8, 0.2, CREAM_F)
W["LobbyFloor"] = lobby_floor
W["Spawn"] = P([16, 1, 16], [0, 0.62, 60], (244, 214, 214), cls="SpawnLocation", Neutral=True, Duration=0)
W["SpawnRing"] = B([20, 0.5, 20], [0, 0.18, 60], CREAM_F, CanCollide=False, CastShadow=False)

# 마을 게시판. 스폰 오른쪽 길가에서 길을 바라봅니다. 소식은 src/shared/News.luau, 창은 News.client.luau.
# Panel(ReadNews 버튼)과 Headline(최신 소식 제목) 이름은 유지하세요.
bx, bz = 31, 68
nb = {"$className": "Folder"}
for q, dz in enumerate((-4.6, 4.6)):
    nb[f"Post{q + 1}"] = P([1, 9, 1], [bx, 4.5, bz + dz], (166, 130, 100), "Wood")
    nb[f"PostBall{q + 1}"] = B([1.5, 1.5, 1.5], [bx, 9.4, bz + dz], (228, 182, 196), CanCollide=False)
nb["Frame"] = P([0.8, 6.4, 9.2], [bx + 0.1, 5.1, bz], (166, 130, 100), "Wood")
nb["Panel"] = P([0.8, 5.6, 8.4], [bx - 0.1, 5.1, bz], (222, 196, 160))
nb["Panel"]["ReadNews"] = {"$className": "ProximityPrompt", "$properties": {"ActionText": "소식 보기", "ObjectText": "마을 게시판", "RequiresLineOfSight": False, "MaxActivationDistance": 12}}
for q, (dx, tilt) in enumerate(((-1.05, 24), (1.05, -24))):
    nb[f"Roof{q + 1}"] = R([2.6, 0.5, 11.4], [bx + dx, 8.95, bz], (170, 208, 190), 0, tilt, CanCollide=False)
nb["Sign"] = P([0.4, 1.3, 5.4], [bx - 0.6, 7.3, bz], (250, 241, 230), CanCollide=False)
board_text(nb["Sign"], "마을 소식", (5.4, 1.3), "Left", 60)
nb["Headline"] = P([0.14, 2.7, 4.4], [bx - 0.56, 4.6, bz], (255, 248, 232), CanCollide=False)
board_text(nb["Headline"], "", (4.4, 2.7), "Left", 60)
for q, (dy, dz, h, w, color) in enumerate(((0.35, -3.2, 1.9, 1.5, (250, 226, 234)), (-1.45, -3.1, 1.3, 1.6, (226, 240, 228)), (0.2, 3.2, 1.6, 1.6, (226, 236, 248)), (-1.5, 3.1, 1.5, 1.4, (252, 238, 204)))):
    nb[f"Paper{q + 1}"] = P([0.12, h, w], [bx - 0.55, 5.1 + dy, bz + dz], color, CanCollide=False, CastShadow=False)
    nb[f"Pin{q + 1}"] = B([0.28, 0.28, 0.28], [bx - 0.65, 5.1 + dy + h / 2 - 0.22, bz + dz], (206, 104, 138), CanCollide=False, CastShadow=False)
nb["PinMain"] = B([0.32, 0.32, 0.32], [bx - 0.68, 5.72, bz], (206, 104, 138), CanCollide=False, CastShadow=False)
if USE_MODELS:  # Codex 모델(assets/blender/VillageBoard). 위의 임시 모양은 모델을 안 쓸 때만 나옵니다
    for name in [n for n in nb if n.startswith(("PostBall", "Roof", "Paper", "Pin"))]: del nb[name]
    for name, o in nb.items():  # 버튼, 글씨, 부딪히는 판은 안 보이게 남깁니다
        if name[0] != "$": o["$properties"].update(Transparency=1, CastShadow=False)
    for name in ("Sign", "Headline"): nb[name]["$properties"]["CFrame"][0] -= 0.05  # 모델 표면과 겹쳐 깜빡이지 않게 살짝 앞으로
    model(nb, "Board", "VillageBoard", bx, bz, (9.2, 9, 0.8), 90, color=(206, 156, 110))
W["NoticeBoard"] = nb

deco = {"$className": "Folder"}
for s, n in ((-1, "L"), (1, "R")):
    # 로비 옆 담: 굽도리 + 본체 + 상단 띠 + 기둥 캡
    x = s * (LOBBY_HALF + 1.5)
    deco["FenceBase" + n] = P([4, 3, LOBBY_LEN], [x, 1.5, LOBBY_LEN / 2], (128, 104, 84), "WoodPlanks")
    deco["Fence" + n] = P([3, 9, LOBBY_LEN], [x, 7.5, LOBBY_LEN / 2], (150, 124, 100), "WoodPlanks")
    deco["FenceRail" + n] = P([4.5, 1.5, LOBBY_LEN], [x, 12.75, LOBBY_LEN / 2], (172, 144, 116), "Wood")
    deco["FenceTop" + n] = border([3, 50, LOBBY_LEN], [x, 37, LOBBY_LEN / 2])
    for k in range(6):
        z = 21 + k * 42.5
        deco[f"FencePost{n}{k}"] = P([5, 15, 5], [x, 7.5, z], (134, 108, 86), "Wood")
        deco[f"FenceCap{n}{k}"] = P([6.5, 1.5, 6.5], [x, 15.75, z], (196, 164, 132), "Wood")
        deco[f"FenceBall{n}{k}"] = B([2.6, 2.6, 2.6], [x, 17.8, z], (226, 170, 186), CanCollide=False)
    # 앞벽(구역 입구 양옆): 굽도리·띠·창문·캡
    fx = s * (LOBBY_HALF + HALF) / 2; fw = LOBBY_HALF - HALF
    deco["FrontBase" + n] = P([fw, 4, 7], [fx, 2, -3], (150, 128, 108), "Ground")
    deco["Front" + n] = P([fw, WALL_H, 6], [fx, WALL_H / 2, -3], (206, 178, 168), "SmoothPlastic")
    deco["FrontStripe" + n] = P([fw, 3, 6.8], [fx, 24, -3], (228, 170, 186))
    deco["FrontCap" + n] = P([fw, 3, 8.5], [fx, WALL_H + 1.5, -3], (140, 168, 128), "Grass")
    for k in range(3):
        wx = fx + s * (-24 + k * 24)
        deco[f"FrontWin{n}{k}"] = P([11, 13, 0.8], [wx, 15, 0.4], (150, 182, 205), CanCollide=False)
        deco[f"FrontWinBar{n}{k}"] = P([0.8, 13, 0.5], [wx, 15, 0.95], (240, 232, 218), CanCollide=False)
        deco[f"FrontWinSill{n}{k}"] = P([13, 1.2, 1.6], [wx, 8, 0.6], (240, 232, 218), CanCollide=False)
        deco[f"FrontWinArch{n}{k}"] = B([12, 5, 1], [wx, 22, 0.4], (228, 170, 186), CanCollide=False)
deco["FenceBackBase"] = P([LOBBY_HALF * 2, 3, 4], [0, 1.5, LOBBY_LEN + 1.5], (128, 104, 84), "WoodPlanks")
deco["FenceBack"] = P([LOBBY_HALF * 2, 9, 3], [0, 7.5, LOBBY_LEN + 1.5], (150, 124, 100), "WoodPlanks")
deco["FenceBackRail"] = P([LOBBY_HALF * 2, 1.5, 4.5], [0, 12.75, LOBBY_LEN + 1.5], (172, 144, 116), "Wood")
deco["FenceBackTop"] = border([LOBBY_HALF * 2, 50, 3], [0, 37, LOBBY_LEN + 1.5])

for name, x, z, color, label in (("TrainSign", -34, 18, (135, 195, 173), "훈련 구역\n양끝을 잡고 쭈욱!"),
                                 ("DailySign", 34, 18, (220, 196, 135), "일일 보상\n상점에서 받아요"),
                                 ("RebirthSign", -32.5, 238, (196, 174, 231), "환생\n상점에서 할 수 있어요"),
                                 ("IndexSign", 32.5, 238, (158, 196, 227), "말랑이 도감\n60종 수집")):
    deco[name + "Pad"] = B([30, 0.5, 24], [x, 0.28, z + 6], shade(color, 1.12), CanCollide=False, CastShadow=False)
    deco[name + "Post"] = P([1.8, 8, 1.8], [x, 4, z], (132, 104, 88), "Wood")  # 판 아래에서 끝나야 글씨를 가리지 않습니다
    deco[name + "Frame"] = P([24.5, 10.5, 0.7], [x, 13, z - 0.35], shade(color, 0.78))
    deco[name] = P([23, 9, 1], [x, 13, z], color)
    board_text(deco[name], label, (23, 9), "Back"); board_text(deco[name + "Frame"], label, (24.5, 10.5), "Front")  # 앞뒤 어느 쪽에서 와도 읽힙니다
    deco[name + "Roof"] = R([25, 1.2, 5], [x, 18.6, z], shade(color, 0.85), 0, 0)
    for q in range(5):
        deco[f"{name}Ball{q}"] = B([2.2, 2.2, 2.2], [x - 10 + q * 5, 19.8, z], shade(color, 1.08), CanCollide=False)
# 축제 마을 장식. 나무 기둥과 화분만 부딪히고, 잎과 깃발은 통과합니다.
def pole(name, x, z, w, h, y=0, collide=True):  # 세운 원기둥
    deco[name] = R([h, w, w], [x, y + h / 2, z], WOOD_F, 0, 90, "Wood", Shape="Cylinder", CanCollide=collide)
for s, n in ((-1, "L"), (1, "R")):
    for j in range(13):  # 울타리 앞의 큰 나무
        z = 10 + 17 * j; tall = (11.8, 15, 14.1, 10.1, 16.1, 16.7, 10.4, 13.2, 17, 12.6, 10.8, 16.2, 15.5)[j]
        pole(f"FestTree{n}{j}", s * 136, z, 2, 8)
        deco[f"FestCrown{n}{j}"] = B([13, tall, 13], [s * 136, 3 + tall / 2, z], hexc(("65B193", "83B977", "B7D78C")[j % 3]), CanCollide=False)
    for k in range(3):  # 가게 뒤쪽 과일나무. 가운데는 가게 이름표가 보이게 비웁니다
        for j, (x, dz, c) in enumerate(((97, -21, "87BD86"), (104, -11, "FFBCAB"), (104, 9, "87BD86"), (97, 19, "FFBCAB"))):
            z = 44 + 78 * k + dz
            pole(f"FestFruitTree{n}{k}{j}", s * x, z, 1.5, 6); deco[f"FestFruit{n}{k}{j}"] = B([10, 12, 10], [s * x, 8.6, z], hexc(c), CanCollide=False)
        if USE_MODELS: spot(deco, f"FestBunting{n}{k}", "FestBunting", s * 98.5, 69 + 78 * k if k < 2 else 173)
        pole(f"FestFlagPost{n}{k}", s * 48, 27 + 78 * k, 0.6, 12)
        deco[f"FestFlag{n}{k}"] = P([0.3, 3, 4], [s * 48, 10.5, 29 + 78 * k], hexc(("EB8081", "F6BE62", "7DABCF")[k]), CanCollide=False)
        if USE_MODELS:
            for j, (x, dz) in enumerate(((54, 43), (54, 34), (52, -29), (62, -33), (34, 43), (34, -35))):
                if j == 5 and k: continue  # 앞 부지의 화분과 같은 자리
                spot(deco, f"FestPot{n}{k}{j}", "FestPot", s * x, 44 + 78 * k + dz); post(deco, f"FestPotBox{n}{k}{j}", s * x, 44 + 78 * k + dz, 2.6, 2)
    for j, z in enumerate((12, 91, 169, 225)):  # 가로등
        pole(f"FestLamp{n}{j}", s * 27, z, 0.7, 8)
        deco[f"FestLampGlass{n}{j}"] = B([2.6, 3.2, 2.6], [s * 27, 8.3, z], CREAM_F, CanCollide=False, CastShadow=False)  # 등갓이 제 불빛을 막지 않게
        deco[f"FestLampCap{n}{j}"] = R([0.6, 2, 2], [s * 27, 10, z], MINT_F, 0, 90, Shape="Cylinder", CanCollide=False, CastShadow=False)
        light(deco, f"FestLampGlow{n}{j}", s * 27, 8.3, z, LAMP_LUX, 26); deco[f"FestLampGlow{n}{j}"]["Light"]["$attributes"]["LampShadow"] = {"Bool": True}
    for j in range(7): deco[f"FestHedge{n}{j}"] = B([4.7, 4.5, 3.4], [s * (17 + 4.4 * j), 2, 252.4], hexc("83B977"), CanCollide=False)
if USE_MODELS: spot(deco, "FestParty", "FestParty", 0, 253.6)

# 로비 베이커리 소품(차양, 진열대, 오븐, 밀가루, 케이크)은 가게를 가리고 새 가판대와 겹쳐 뺐습니다. 로비는 말랑이 가판대 느낌으로 꾸밉니다.
if not USE_MODELS:
    awning(deco, "BakeryAwningL", -52, 52, 34)
    awning(deco, "BakeryAwningR", 52, 52, 34)
    display_case(deco, "BakeryCaseL", -52, 58)
    display_case(deco, "BakeryCaseR", 52, 58)
    oven(deco, "BakeryOven", -58, 150)
    flour_sacks(deco, "BakeryFlour", 52, 148)
    cake_stand(deco, "BakeryCake", 58, 205, 1.15)
    cake_stand(deco, "BakeryCakeSmall", -58, 205, 0.85)

# 딸기 열기구와 승강장(Codex 모델, assets/blender/Festival/Berry). 로비 뒤쪽 오른편에서 가게 쪽을 봅니다.
# 아직 타고 날 수는 없습니다. 모델은 부딪히지 않고, 걸어 다니는 발판과 벽은 아래의 보이지 않는 상자로 만듭니다.
if USE_MODELS:
    dx, dz = 91, 241.39  # 승강장 가운데
    spot(deco, "BerryDock", "BerryDock", dx, dz)
    for name, up in (("BerryBasket", 2.825), ("BerryEnvelope", 15.22)):
        spot(deco, name, name, dx, 244.5); deco[name]["$properties"]["CFrame"][1] = up + 0.5
    def block(name, x0, x1, y0, y1, low, high, cls="Part"):  # 승강장 도면(x 왼쪽-오른쪽, y 앞-뒤) 그대로 적습니다
        deco["Berry" + name] = P([x1 - x0, high - low, y1 - y0], [round(dx - (x0 + x1) / 2, 3), round((low + high) / 2, 3), round(dz + (y0 + y1) / 2, 3)],
                                 (255, 255, 255), Transparency=1, CastShadow=False, cls=cls)
    block("Deck", -21, 20.9, -2.5, 9.1, 0, 3.27)
    block("Ramp", -4, 4, -9.1, -2.5, 0, 3.27, "WedgePart"); block("Stairs", 11.5, 19, -8.9, -2.5, 0, 3.27, "WedgePart")
    block("Rail", -20.4, 20.4, 8.5, 9.1, 3.27, 6); block("Bench", -19, -8, 5.1, 7.1, 3.27, 4.6)
    for n, x in (("L", -19.3), ("R", -8.2)):
        for m, y in (("F", 2.9), ("B", 8.4)): block("Canopy" + n + m, x - 0.35, x + 0.35, y - 0.35, y + 0.35, 3.27, 11)
    block("BasketL", -5.6, -5, -0.7, 6.9, 3.27, 6); block("BasketR", 5, 5.6, -0.7, 6.9, 3.27, 6); block("BasketB", -5.6, 5.6, 6.4, 6.9, 3.27, 6)
    block("BasketFL", -5.6, -2.2, -0.8, -0.3, 3.27, 6); block("BasketFR", 2.2, 5.6, -0.8, -0.3, 3.27, 6)  # 앞은 가운데가 문

# 말랑 관람차(Codex 모델, assets/blender/Festival/Wheel/Kit). 로비 뒤쪽 왼편, 열기구 맞은편. 도는 것은 Wheel.client.luau가 맡습니다.
# 좌표는 조립 자료(README.md) 그대로 (관람차 가운데에서 x, 높이, z)입니다. 아직 탈 수는 없습니다.
if USE_MODELS:
    wx, wz, hub = -92, 244, 31
    def sky(name, kind, x, y, z):  # y = 모델 바닥 높이
        spot(deco, name, kind, round(wx + x, 4), round(wz + z, 4)); deco[name]["$properties"]["CFrame"][1] = round(y + 0.5, 4)
    sky("SkyFrame", "SkyFrame", 0, 0, 0.35); sky("SkyPlatform", "SkyPlatform", 0, 0.055, -6.775); sky("SkyWheel", "SkyWheel", 0, 7.35, -0.209915)
    for n in range(8):
        ax, ay = -23 * math.cos(n * math.pi / 4), hub + 23 * math.sin(n * math.pi / 4)
        sky(f"SkyCabin{n}", "SkyCabin" + ("Rose", "Blue", "Honey", "Mint")[n % 4], ax, ay - 6.55, -0.04)
        sky(f"SkyGate{n}", "SkyGate", ax, ay - 5.95, -2.62)
    deco["SkyWheelHub"] = P([1, 1, 1], [wx, hub, wz], (255, 255, 255), Transparency=1, CastShadow=False, CanCollide=False, CanQuery=False, CanTouch=False)
    def wall(name, x0, x1, y0, y1, z0, z1):  # 보이지 않는 벽과 발판
        deco["Sky" + name] = P([round(x1 - x0, 3), round(y1 - y0, 3), round(z1 - z0, 3)], [round(wx + (x0 + x1) / 2, 3), round((y0 + y1) / 2, 3), round(wz + (z0 + z1) / 2, 3)],
                               (255, 255, 255), Transparency=1, CastShadow=False)
    wall("Deck", -21.5, 21.5, 0, 2.05, -10.05, -3.25); wall("Base", -21, 21, 0, 1.1, -3.25, 7.5)
    wall("Pit", -14, 14, 1.1, 13, -3.2, 3.2)  # 지나가는 탑승칸 밑으로 들어가지 못하게
    for s, n in ((-1, "L"), (1, "R")):
        deco["SkyStairs" + n] = R([6.9, 1.99, 5], [wx + s * 24, 1.055, wz - 6.55], (255, 255, 255), -90 * s, 0, Transparency=1, CastShadow=False, cls="WedgePart")
        lo, hi = sorted((s * 3.8, s * 20.2)); wall("Rail" + n, lo, hi, 2.05, 4.5, -9.9, -9.5)
        wall("SignPost" + n, s * 6 - 0.3, s * 6 + 0.3, 2.05, 10.4, -10.07, -9.53); wall("Leg" + n, s * 12.9 - 2.1, s * 12.9 + 2.1, 1.1, 9, 5.2, 7.8)
        note = P([5, 1.7, 0.1], [wx + s * 15, 4, wz - 10.24], (255, 255, 255), Transparency=1, CastShadow=False, CanCollide=False)
        board_text(note, "곧 열려요!", (5, 1.7), "Front", 60); deco["SkyNote" + n] = note
    title = P([11.3, 1.9, 0.1], [wx, 9.1, wz - 10.26], (255, 255, 255), Transparency=1, CastShadow=False, CanCollide=False)
    board_text(title, "말랑 관람차", (11.3, 1.9), "Front", 60); deco["SkyTitle"] = title
    light(deco, "SkyGlow", wx, 8, wz - 7, LAMP_LUX, 30)
W["LobbyDeco"] = deco

# ── 구역 ────────────────────────────────────────────────────────────────
# 이름, 바닥 체커(A,B,줄눈), 길(A,B,테두리), 벽, 벽 띠, 캡, 기둥, 창유리
Z = [
 ("베이커리 마을", ((234, 214, 190), (218, 194, 170), (182, 156, 132)), ((230, 184, 196), (218, 166, 182), (198, 140, 160)),
  (222, 186, 194), (240, 224, 206), (246, 236, 222), (176, 142, 116), (168, 198, 216)),
 ("과일 정원", ((158, 196, 146), (140, 180, 130), (104, 142, 96)), ((222, 196, 158), (208, 180, 142), (176, 148, 112)),
  (226, 198, 168), (168, 200, 150), (240, 232, 205), (128, 108, 86), (170, 208, 196)),
 ("동물 협곡", ((200, 218, 234), (182, 202, 224), (148, 174, 200)), ((222, 234, 244), (204, 222, 238), (168, 192, 216)),
  (172, 196, 218), (232, 240, 246), (238, 246, 250), (136, 164, 192), (196, 226, 240)),
 ("별빛 동굴", ((98, 90, 128), (84, 76, 112), (60, 54, 84)), ((124, 110, 158), (108, 96, 140), (78, 68, 106)),
  (82, 76, 108), (150, 134, 186), (160, 144, 198), (130, 116, 164), (196, 182, 230)),
]
end = -ZONE_LEN * len(Z)
# 장애물 코스(gogang-Log.md). 만들어 봤지만 사용자가 원래 몬스터 방식으로 되돌리기로 해서 꺼 둡니다(2027-01-01). True면 1구역의 둥지와 몬스터 집 대신 코스가 놓입니다
USE_OBBY = False
PIT = (30, 62, -24, -228, -60)  # 코스 아래의 낭떠러지: 가운데에서 안쪽 끝, 바깥쪽 끝, 앞, 뒤, 바닥 높이. 양옆에 하나씩
USE_MONSTERS = True  # False면 모든 구역의 둥지와 몬스터가 사라집니다(시험용). 코드는 지우지 않습니다
def pit_ground(f, color, under):
    """코스 자리를 파낸 바닥. 가운데 길과 벽 쪽 바닥은 남기고, 낭떠러지 벽은 케이크 층처럼 칠합니다."""
    x0, x1, z0, z1, deep = PIT; side = HALF + 6
    def piece(name, a, b, za, zb):
        f["Floor" + name] = P([b - a, 0.5, za - zb], [(a + b) / 2, -0.25, (za + zb) / 2], color, CastShadow=False)
        f["Ground" + name] = P([b - a, 4, za - zb], [(a + b) / 2, -2.5, (za + zb) / 2], under)
    piece("Middle", -x0, x0, 0, -ZONE_LEN)
    for s, n in ((1, "R"), (-1, "L")):
        for name, a, b, za, zb in (("Edge", x1, side, 0, -ZONE_LEN), ("Front", x0, x1, 0, z0), ("Back", x0, x1, z1, -ZONE_LEN)): piece(name + n, *sorted((s * a, s * b)), za, zb)
        mid, wide, long, cz = s * (x0 + x1) / 2, x1 - x0, z0 - z1, (z0 + z1) / 2
        f["PitFloor" + n] = P([wide + 2, 1, long + 2], [mid, deep - 0.5, cz], (240, 190, 204), CastShadow=False)
        top = -4.5; layers = ((246, 226, 190), (252, 242, 232), (232, 168, 186), (252, 242, 232), (206, 158, 112))
        for k, c in enumerate(layers):  # 케이크 층
            h = (top - deep) / len(layers); y = top - h * (k + 0.5)
            for m, (w, l, x, z) in enumerate(((1, long, s * (x0 - 0.5), cz), (1, long, s * (x1 + 0.5), cz), (wide + 2, 1, mid, z0 + 0.5), (wide + 2, 1, mid, z1 - 0.5))):
                f[f"PitWall{n}{k}_{m}"] = P([w, h, l], [x, round(y, 3), z], c, CastShadow=False)
        for a, b, m in ((z0, -28.5, 0), (-41.5, z1, 1)):  # 가운데 길을 걷다 빠지지 않게 낮은 울타리. 경사로 자리는 비웁니다
            f[f"PitRail{n}{m}"] = P([1, 0.8, a - b], [s * (x0 - 0.8), 2.6, (a + b) / 2], (252, 242, 226), "Plastic")
            f[f"PitGuard{n}{m}"] = P([1, 3, a - b], [s * (x0 - 0.8), 1.5, (a + b) / 2], (255, 255, 255), Transparency=1, CastShadow=False)
            for q in range(max(2, round((a - b) / 16) + 1)):
                f[f"PitPost{n}{m}_{q}"] = P([1.1, 2.6, 1.1], [s * (x0 - 0.8), 1.3, round(a - 0.6 - (a - b - 1.2) * q / max(1, round((a - b) / 16)), 3) if a - b > 16 else (a - 0.6 if q == 0 else b + 0.6)], (236, 172, 190), "Plastic")
def obby_bakery(f):
    """1구역: 오른쪽으로 들어가 안쪽에서 길 위 다리를 건너 왼쪽으로 돌아옵니다. 가운데 길(폭 26)은 2~4구역에서 말랑이를 옮기는 길이라 비워 둡니다.
    발판 사이는 5.3스터드 이하입니다(속도 22의 점프는 약 11). 움직이는 것은 Move 속성을 보고 ObbyView.client.luau가 움직입니다."""
    o = {"$className": "Folder"}; X, TOP = 46, 3
    COOKIE, CHOCO, CREAM, BREAD, CRUST, PINK_, MINT_, WAFFLE, STEEL = (222, 178, 128), (150, 108, 82), (252, 242, 226), (244, 218, 172), (206, 150, 98), (236, 172, 190), (160, 212, 190), (232, 186, 120), (214, 206, 204)
    def slab(name, x, z, w, l, top, color, thick=1.4, trim=None):
        o[name] = P([w, thick, l], [x, round(top - thick / 2, 3), z], color)
        if trim: o[name + "Trim"] = P([w + 0.5, 0.5, l + 0.5], [x, round(top - thick - 0.2, 3), z], trim, CanCollide=False)
    def disc(name, x, z, d, top, color, thick=1.4):  # 눕힌 원판
        o[name] = R([thick, d, d], [x, round(top - thick / 2, 3), z], color, 0, 90, Shape="Cylinder")
    def check(n, x, z, w, l, top, flag=True):  # 체크포인트: 보이지 않는 판정 상자와 깃발
        o[f"Check{n}"] = P([w, 9, l], [x, top + 4.6, z], (255, 255, 255), Transparency=1, CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False)
        if flag:
            s = 1 if x > 0 else -1
            o[f"Pole{n}"] = R([8, 0.5, 0.5], [x + s * (w / 2 - 1), top + 4, z], CREAM, 0, 90, Shape="Cylinder", CanCollide=False)
            o[f"Flag{n}"] = P([0.25, 2.4, 3.6], [x + s * (w / 2 - 1), top + 6.6, z + 2], STEEL, CanCollide=False, attrs={"Stage": n})
    def pin(name, x, z, length, period, phase=0):  # 도는 밀대. 밟지 말고 뛰어넘습니다
        o[name + "Axis"] = R([2.6, 2.2, 2.2], [x, TOP + 1.3, z], CHOCO, 0, 90, Shape="Cylinder")
        o[name] = P([length, 1.7, 1.7], [x, TOP + 1.25, z], BREAD, "Wood", Shape="Cylinder", CanCollide=False, attrs={"Move": "spin", "Period": period, "Phase": phase, "Range": 0})
    def stick(name, x, z, top, d=2.4, color=CREAM):  # 낭떠러지 바닥까지 내려가는 기둥
        low = PIT[4]; o[name + "Stick"] = R([round(top - low, 3), d, d], [x, round((top + low) / 2, 3), z], color, 0, 90, Shape="Cylinder")
    # 출발
    slab("StartPad", X, -35, 24, 18, TOP, CREAM, trim=PINK_); check(0, X, -35, 23, 17, TOP, False)
    o["StartRamp"] = R([12, TOP, 8], [X - 16, TOP / 2, -35], CREAM, 90, 0, cls="WedgePart")
    # 장애물 1: 쿠키 징검다리
    for k, dx in enumerate((-3, 3, -3, 3, 0)):
        z = -53 - 13 * k; stick(f"Cookie{k}", X + dx, z, TOP - 1.4, color=(CREAM, PINK_, MINT_)[k % 3]); disc(f"Cookie{k}", X + dx, z, 9, TOP, COOKIE)
        for q, (cx, cz) in enumerate(((-2, 1), (1.6, 2), (0.4, -2.2), (-2.4, -1.8), (2.6, -0.8))): o[f"Chip{k}_{q}"] = B([1, 0.5, 1], [X + dx + cx, TOP + 0.05, z + cz], CHOCO, CanCollide=False, CastShadow=False)
    slab("Rest1", X, -121, 22, 14, TOP, CREAM, trim=MINT_); check(1, X, -121, 21, 13, TOP)
    # 장애물 2: 회전 밀대 둘
    slab("Board1", X, -150, 16, 44, TOP, WAFFLE, trim=CRUST); pin("Pin1", X, -140, 15, 5.5); pin("Pin2", X, -160, 15, 5.5, 0.25)
    # 장애물 3: 식빵 트램펄린. 안쪽 다리(높이 16)까지 튀어 오릅니다
    o["Toast"] = P([14, 1.6, 12], [X, 1.9, -180], BREAD, attrs={"Move": "bounce", "Period": 1, "Phase": 0, "Range": 98})
    o["ToastCrust"] = P([15, 1.3, 13], [X, 1.6, -180], CRUST, CanCollide=False)
    HIGH = 16
    slab("Rest2", X, -200, 22, 16, HIGH, CREAM, trim=MINT_); check(2, X, -200, 21, 15, HIGH)
    for s in (-1, 1): o["Column" + ("L" if s < 0 else "R")] = R([14, 6, 6], [s * X, 7, -200], PINK_, 0, 90, Shape="Cylinder"); stick("Column" + ("L" if s < 0 else "R"), s * X, -200, 0.5, 6, PINK_)
    # 장애물 4: 크루아상 시소 둘. 아래는 가운데 길이라 높이 14까지 비어 있습니다
    for n, x in (("Seesaw1", 23), ("Seesaw2", -20)):
        o[n] = P([22, 1.2, 10], [x, HIGH - 0.6, -200], COOKIE, attrs={"Move": "seesaw", "Period": 7, "Phase": 0 if x > 0 else 0.5, "Range": 9})
    slab("Island", 1, -200, 14, 12, HIGH, CREAM, trim=PINK_)
    slab("Landing", -X, -200, 22, 16, HIGH, CREAM, trim=PINK_)
    # 장애물 5: 오븐 김을 타고 오르내리는 쟁반 둘
    for n, z, mid, ph in (("Tray1", -184, 12, 0), ("Tray2", -170, 7, 0.5)):
        o[n] = P([12, 1, 12], [-X, mid - 0.5, z], STEEL, attrs={"Move": "lift", "Period": 8, "Phase": ph, "Range": 4})
    slab("Rest3", -X, -154, 22, 14, TOP, CREAM, trim=MINT_); check(3, -X, -154, 21, 13, TOP)
    # 마지막: 와플 징검다리와 밀대 하나
    for k, dx in enumerate((3, -3, 3, -3, 0)):
        z = -138 + 13 * k; stick(f"Waffle{k}", -X + dx, z, TOP - 1.4, color=(MINT_, CREAM, PINK_)[k % 3]); slab(f"Waffle{k}", -X + dx, z, 9, 9, TOP, WAFFLE)
        for q in (-2.2, 2.2):
            o[f"WaffleX{k}_{q}"] = P([9.1, 0.3, 0.6], [-X + dx, TOP, z + q], CRUST, CanCollide=False, CastShadow=False); o[f"WaffleZ{k}_{q}"] = P([0.6, 0.3, 9.1], [-X + dx + q, TOP + 0.01, z], CRUST, CanCollide=False, CastShadow=False)
    slab("Board2", -X, -61, 16, 32, TOP, WAFFLE, trim=CRUST); pin("Pin3", -X, -61, 15, 4.6)
    slab("FinishPad", -X, -32, 24, 18, TOP, CREAM, trim=PINK_); check(4, -X, -32, 23, 17, TOP, False)
    o["FinishRamp"] = R([12, TOP, 8], [-X + 16, TOP / 2, -32], CREAM, -90, 0, cls="WedgePart")
    for s in (-1, 1): o["ArchPost" + ("L" if s < 0 else "R")] = R([13, 1.8, 1.8], [-X + s * 10, TOP + 6.5, -38], PINK_, 0, 90, Shape="Cylinder")
    for x, sign, text, z, y in ((-X, "FinishSign", "결승", -38, TOP + 12), (X, "StartSign", "출발", -42.5, TOP + 12)):
        o[sign] = P([22, 4.4, 1], [x, y, z], CREAM); board_text(o[sign], text, (22, 4.4), "Back"); board_text(o[sign], text, (22, 4.4), "Front")
    for s in (-1, 1): o["StartPost" + ("L" if s < 0 else "R")] = R([13, 1.8, 1.8], [X + s * 10, TOP + 6.5, -42.5], MINT_, 0, 90, Shape="Cylinder")
    o["Prize"] = P([1, 1, 1], [-X, TOP + 0.5, -29], CREAM, Transparency=1, CanCollide=False, CanQuery=False, CanTouch=False, CastShadow=False)  # 말랑이 상자 자리
    for part in o.values():  # 로블록스 스타일(사용자가 정함): 단순한 블록과 플라스틱 재질
        if isinstance(part, dict) and part["$properties"]["Material"] in ("SmoothPlastic", "Wood"): part["$properties"]["Material"] = "Plastic"
    for name, x, z, d in (("StartPad", X, -35, 7), ("Rest1", X, -121, 6), ("Board1A", X, -138, 5), ("Board1B", X, -162, 5), ("ToastLeg", X, -180, 5), ("Rest3", -X, -154, 6), ("Board2", -X, -61, 6), ("FinishPad", -X, -32, 7)): stick(name, x, z, 1, d, PINK_ if "Board" in name else MINT_)
    f["Obby"] = o
    for j, z in enumerate((-62, -98, -134, -170, -222)):  # 벽 앞의 컵케이크 나무
        for s, n in ((-1, "L"), (1, "R")): model(f, f"Deco{n}{j}", "CupcakeTree", s * 66, z, (4, 14, 4), j * 70)
for i, (name, floor, road, wall, stripe, cap, rib, glass) in enumerate(Z):
    z0 = -ZONE_LEN * i; mid = z0 - ZONE_LEN / 2; f = {"$className": "Folder"}
    pit = USE_MODELS and i == 0 and USE_OBBY
    if pit: pit_ground(f, mix(floor[0], floor[1], 0.5), floor[2])
    else: f["Ground"] = P([HALF * 2 + 12, 4, ZONE_LEN], [0, -2.3, mid], floor[2])
    if not pit: floor_tiles(f, "Floor", 0, mid, HALF * 2 + 12, ZONE_LEN, 17, floor[0], floor[1], floor[2],
                mat="Grass" if i == 1 else "SmoothPlastic")
    if i == 0 and FLOOR_TEXTURE:
        f["FloorMiddle" if pit else "FloorFloor"]["Tile"] = {"$className": "Texture", "$properties": {"Texture": f"rbxassetid://{FLOOR_TEXTURE}", "Face": "Top", "StudsPerTileU": 32, "StudsPerTileV": 32}}
    road_strip(f, "Path", mid, ZONE_LEN, 26, road[0], road[1], road[2])
    bakery = USE_MODELS and i == 0
    for s, n in ((-1, "L"), (1, "R")):
        if bakery:  # 벽 6칸과 이음새마다 초콜릿 기둥
            step = ZONE_LEN / 6
            for k in range(6):
                model(f, f"BakeryWall{n}{k}", "BakeryWall", s * (HALF + 3), z0 - step * (k + 0.5), (step, WALL_H, 6), s * 90, (step / 42, 1, 1))
                model(f, f"BakeryPillar{n}{k}", "BakeryPillar", s * (HALF - 0.5), z0 - step * k - (5 if k == 0 else 0), (9, WALL_H, 5), s * 90, color=(150, 118, 100))
            continue
        wx = s * (HALF + 3)
        f["WallBase" + n] = P([7, 4, ZONE_LEN], [wx, 2, mid], shade(wall, 0.8), "Ground")
        f["Wall" + n] = P([6, WALL_H, ZONE_LEN], [wx, WALL_H / 2, mid], wall)
        f["WallStripe" + n] = P([6.8, 3, ZONE_LEN], [wx, 24, mid], stripe)
        f["WallStripeLow" + n] = P([6.8, 1.5, ZONE_LEN], [wx, 6.5, mid], stripe)
        f["Cap" + n] = P([9, 3, ZONE_LEN], [s * (HALF + 3.5), WALL_H + 1.5, mid], cap)
        for k in range(6):  # 기둥: 몸통+받침+캡+장식구
            zz = z0 - 22 - k * 42; h = WALL_H - 4
            px = s * (HALF - 1)
            if i == 2:
                f[f"Rib{n}{k}"] = R([7, h, 7], [px, h / 2 - 1, zz], rib, 20 * k, -s * 7, "Ice")
            else:
                f[f"Rib{n}{k}"] = P([5, h, 9], [px, h / 2, zz], rib, "Wood" if i < 2 else "Basalt")
                f[f"RibBase{n}{k}"] = P([6.5, 3, 10.5], [px, 1.5, zz], shade(rib, 0.82), "Ground")
                f[f"RibCap{n}{k}"] = P([6.5, 2, 10.5], [px, h + 1, zz], cap)
            f[f"RibBall{n}{k}"] = B([3.4, 3.4, 3.4], [px, h + 3.6, zz], stripe, CanCollide=False)
            if i == 3:
                f[f"Gem{n}{k}"] = R([2.4, 7, 2.4], [s * (HALF - 6), 4 + k % 3 * 6, zz - 18], (170, 152, 200), 30 * k, s * 32, CanCollide=False)
        for k in range(5):  # 아치 창문(기둥 사이): 틀+유리+십자살+턱
            zz = z0 - 43 - k * 42; ix = s * (HALF - 0.4)
            f[f"WinFrame{n}{k}"] = P([0.8, 14, 13], [ix, 15.5, zz], cap, CanCollide=False)
            f[f"WinGlass{n}{k}"] = P([0.6, 12, 11], [s * (HALF - 0.85), 15.5, zz], glass, CanCollide=False)
            f[f"WinBarV{n}{k}"] = P([0.5, 12, 0.8], [s * (HALF - 1.25), 15.5, zz], cap, CanCollide=False)
            f[f"WinBarH{n}{k}"] = P([0.5, 0.8, 11], [s * (HALF - 1.25), 15.5, zz], cap, CanCollide=False)
            f[f"WinArch{n}{k}"] = B([1, 6, 13.5], [ix, 23.5, zz], stripe, CanCollide=False)
            f[f"WinSill{n}{k}"] = P([1.8, 1.2, 14.5], [s * (HALF - 0.7), 8, zz], cap, CanCollide=False)
    f["Line"] = P([HALF * 2, 0.3, 3], [0, 0.15, z0 - 1.5], rib, "Wood" if i < 2 else "Basalt", CanCollide=False)
    for q, dx in enumerate(() if bakery else (-60, -30, 0, 30, 60)):  # 입구 경계 장식구
        f[f"LineBall{q}"] = B([2.2, 2.2, 2.2], [dx, 1.4, z0 - 1.5], stripe, CanCollide=False)
    if bakery:  # 입구 간판: 케이크 판과 두 줄 입체 글씨(앞뒤). 밑으로 18스터드가 비고 기둥 두 개만 부딪힙니다
        spot(f, "Gate", "LobbySign", 0, z0 - 3, 180)
        for q, sx in enumerate((-30, 30)): post(f, f"GatePost{q}", sx, z0 - 3, 3.4, 20)
        for n, dz, face in (("Front", -1.95, 180), ("Back", -4.05, 0)):  # 글씨는 바닥에서 22.15 위, 판에 살짝 파묻어 붙임
            spot(f, "GateText" + n, "World1SignText", 0, z0 + dz, face); f["GateText" + n]["$properties"]["CFrame"][1] += 22.15
    else:
        f["SignPost"] = P([1.5, 6.3, 1.5], [-34, 3.15, z0 - 6], (110, 90, 72), "Wood")
        f["SignFrame"] = P([15.5, 7.5, 0.7], [-34, 10, z0 - 6.35], shade(rib, 0.8), "Wood")
        f["Sign"] = P([14, 6, 1], [-34, 10, z0 - 6], mix(cap, (255, 255, 255), 0.3), "Wood",
                      attrs={"Label": f"{i + 1}구역 · {name}", "LabelHeight": 5, "LabelSize": 3})
        board_text(f["Sign"], "추천 속도", (14, 6), "Back")  # 숫자와 색은 SpeedSign.client.luau가 Rules.ZONE_LEVEL로 적습니다
    # 몬스터 집은 지키는 둥지보다 안쪽(출구 반대편)에 둡니다. 출구 쪽에 두면 도망갈 길을 막습니다.
    # 몬스터 집: 바닥판 + 지붕 아치 + 입구 어둠판 (Den 이름 유지)
    obby = bakery and USE_OBBY
    guarded = USE_MONSTERS and not obby
    for den, dx, dz, w, l in (("Den", 0, -238, 22, 18), ("Den2", 50, -186, 18, 16), ("Den3", -50, -136, 18, 16)) if guarded else ():
        if bakery:  # 집 모양은 Blender 모델. 옆벽·뒷벽·지붕은 부딪히고, 앞(출구 쪽)만 트여 있습니다
            f[den] = R([w, 1, l], [dx, 0.5, z0 + dz], rib, 180, 0, Transparency=1, CastShadow=False,
                       attrs={"Model": {"Den": "DenMole", "Den2": "DenCat", "Den3": "DenDog"}[den], "ScaleX": w / 18, "ScaleY": 1.2, "ScaleZ": l / 16})
            cz, k, h = z0 + dz, w / 18, 1.2  # h: 머리가 지붕에 닿지 않게 높인 배율
            for q, (size, pos) in enumerate((([1.8 * k, 9.5 * h, 12.6 * l / 16], [dx - 7.1 * k, 5.4 * h, cz - 0.4]), ([1.8 * k, 9.5 * h, 12.6 * l / 16], [dx + 7.1 * k, 5.4 * h, cz - 0.4]),
                                             ([15.6 * k, 9.5 * h, 1.2], [dx, 5.4 * h, cz - 6.3 * l / 16]), ([15.6 * k, 1, 12.6 * l / 16], [dx, 10.4 * h, cz - 0.4]))):
                f[f"House{den}Wall{q}"] = P([round(v, 3) for v in size], [round(v, 3) for v in pos], (255, 255, 255), Transparency=1, CastShadow=False)
            continue
        f[den] = P([w, 1, l], [dx, 0.5, z0 + dz], rib, "Wood" if i < 2 else "Basalt")
        f["House" + den + "Mat"] = P([w - 4, 0.3, l - 4], [dx, 1.15, z0 + dz], stripe, CanCollide=False, CastShadow=False)
        for q, sx in enumerate((-1, 1)):
            f[f"House{den}Post{q}"] = P([1.6, 9, 1.6], [dx + sx * (w / 2 - 1), 5.5, z0 + dz + l / 2 - 1], shade(rib, 0.85), "Wood")
        f["House" + den + "Roof"] = R([w + 3, 1.2, 7], [dx, 10.8, z0 + dz + l / 2 - 2.5], shade(stripe, 0.92), 0, 0)
        f["House" + den + "Sign"] = B([3, 3, 1], [dx, 8.6, z0 + dz + l / 2 + 0.6], stripe, CanCollide=False)
    for j, (nx, nz, luck) in enumerate(((-25, -105, 1), (25, -155, 1.5), (0, -205, 2)) if guarded else ()):
        if bakery:
            f[f"Nest{j + 1}"] = P([13, 1.4, 13], [nx, 0.7, z0 + nz], (196, 164, 132), Transparency=1, CastShadow=False,
                                  attrs={"Luck": luck, "Model": "BakeryNest", "ScaleX": 1, "ScaleY": 1, "ScaleZ": 1})
            continue
        f[f"Nest{j + 1}"] = B([13, 1.4, 13], [nx, 0.7, z0 + nz], (196, 164, 132), "Wood", attrs={"Luck": luck})
        f[f"CushionRim{j + 1}"] = B([14.5, 1.2, 14.5], [nx, 1.3, z0 + nz], stripe, CanCollide=False)
        f[f"Cushion{j + 1}"] = B([10.5, 1.6, 10.5], [nx, 1.8, z0 + nz], (250, 243, 230), CanCollide=False)
        for q in range(8):  # 쿠션 둘레 구슬 장식
            f[f"CushionBead{j + 1}_{q}"] = B([1.5, 1.5, 1.5], [nx + math.cos(q * 0.785) * 6.4, 1.9, z0 + nz + math.sin(q * 0.785) * 6.4], stripe, CanCollide=False)
    for j, (dx, dz) in enumerate(() if obby else ((-52, -45), (54, -72), (-56, -128), (50, -190), (16, -60), (-14, -132))):
        n = f"Deco{j + 1}"
        if bakery:  # 컵케이크 나무 4그루와 케이크 받침대 2개. 길 가까이의 것은 살짝 바깥으로
            if j < 4: model(f, n, "CupcakeTree", dx * (1.06 if j == 3 else 1), z0 + (-52, -72, -160, -158)[j], (4, 14, 4), j * 70)  # 몬스터 집과 겹치지 않는 자리
            else: model(f, n, "CakeStand", dx + (6 if dx > 0 else -8), z0 + dz, (3, 15, 3), j * 50)
        elif i == 0:  # 거대 디저트: 받침+기둥+본체+아이싱+체리
            cols = [(231, 174, 193), (231, 212, 174), (189, 219, 236), (205, 240, 213), (229, 193, 166), (229, 212, 243)]
            f[n + "Base"] = B([8, 1.2, 8], [dx, 0.6, z0 + dz], (196, 164, 132), "Wood")
            f[n] = P([3, 11, 3], [dx, 5.5, z0 + dz], (244, 238, 228))
            f[n + "Top"] = B([11, 7, 11], [dx, 13, z0 + dz], cols[j], CanCollide=False)
            f[n + "Icing"] = B([11.6, 3, 11.6], [dx, 15.4, z0 + dz], (250, 239, 243), CanCollide=False)
            f[n + "Cherry"] = B([2.6, 2.6, 2.6], [dx, 17.6, z0 + dz], (204, 122, 129), CanCollide=False)
        elif i == 1:  # 과일 나무
            cols = [(150, 196, 138), (140, 186, 128), (162, 204, 146), (146, 190, 134), (156, 200, 142), (138, 182, 126)]
            fruits = [(227, 150, 160), (230, 180, 120), (196, 220, 150), (240, 216, 140), (199, 166, 229), (231, 174, 196)]
            tree(f, n, dx, z0 + dz, cols[j], fruits[j], 0.95)
        elif i == 2:  # 얼음 기둥 + 눈모자 + 받침
            f[n + "Base"] = B([9, 1.6, 9], [dx, 0.8, z0 + dz], (210, 228, 240), "Snow")
            f[n] = R([4.5, 12 + j % 3 * 3, 4.5], [dx, 6, z0 + dz], rib, 35 * j, 8, "Ice")
            f[n + "Top"] = B([6.5, 3.5, 6.5], [dx, 12 + j % 3 * 2, z0 + dz], (238, 246, 250), "Snow", CanCollide=False)
            tree(f, n + "Pine", dx + (10 if dx < 0 else -10), z0 + dz - 8, (128, 176, 160), (238, 246, 250), 0.8, (104, 88, 76))
        else:  # 바위 + 수정 + 작은 버섯등
            f[n] = R([8, 6.5, 8], [dx, 2.8, z0 + dz], rib, 25 * j, 10, "Basalt")
            f[n + "Top"] = R([2.4, 6, 2.4], [dx, 8, z0 + dz], (220, 202, 152), 30 * j, 18, CanCollide=False)
            f[n + "Shard"] = R([1.6, 4, 1.6], [dx + 4.5, 2, z0 + dz + 3], (186, 168, 220), 20 * j, -24, CanCollide=False)
            f[n + "ShroomStem"] = P([1.2, 2.5, 1.2], [dx - 5, 1.25, z0 + dz + 4], (232, 226, 214), CanCollide=False)
            f[n + "ShroomCap"] = B([4, 2, 4], [dx - 5, 3.2, z0 + dz + 4], (196, 164, 220), CanCollide=False)
    # 구역 길가 화분·벤치(밀도 보강, 길은 비움)
    for j, (dx, dz) in enumerate(((-20, -35), (20, -85), (-20, -170), (20, -220))):
        if bakery:
            model(f, f"Pot{j}", "BerryPlanter", dx, z0 + dz, (4.6, 6, 4.6), j * 90); continue
        bush(f, f"Pot{j}", dx, z0 + dz, shade(stripe, 0.9) if i != 1 else (140, 186, 128), cap, 0.9)

    if obby: obby_bakery(f)
    if bakery:  # 길 양옆 가로등
        for j, (dx, dz) in enumerate(((20, -28), (-20, -70), (20, -118), (-20, -150), (20, -190), (-20, -215))):
            lamp(f, f"CandyLamp{j}", dx, z0 + dz)
    if bakery and not obby:  # 앞면이 가운데 길을 보게 놓음
        model(f, "BakeryCaseA", "DisplayCase", -56, z0 - 26, (19, 9.8, 8), -90)
        model(f, "BakeryCaseB", "DisplayCase", 56, z0 - 214, (19, 9.8, 8), 90)
        oven_model(f, "BakeryOvenA", 57, z0 - 40, 90)
        awning_model(f, "BakeryAwningA", -56, z0 - 26, -90); awning_model(f, "BakeryAwningB", 56, z0 - 214, 90)
        model(f, "BakeryFlourA", "FlourSacks", -58, z0 - 205, (11, 8, 6.5), -90)
        model(f, "BakeryFlourB", "FlourSacks", 60, z0 - 56, (11, 8, 6.5), 90)
        model(f, "BakeryCakeA", "CakeStand", -56, z0 - 88, (3, 15, 3), 0)
    if i == 0 and not bakery:  # 1구역 베이커리 마을: 진열대·오븐·포대·차양·케이크 (길·둥지·집 동선은 비움)
        display_case(f, "BakeryCaseA", -52, z0 - 30)
        display_case(f, "BakeryCaseB", 52, z0 - 178)
        awning(f, "BakeryAwningA", -52, z0 - 24, 30)
        awning(f, "BakeryAwningB", 52, z0 - 172, 30)
        oven(f, "BakeryOvenA", 56, z0 - 52)
        flour_sacks(f, "BakeryFlourA", -58, z0 - 205)
        cake_stand(f, "BakeryCakeA", -54, z0 - 88, 1.0)
        f["BakeryMenuA"] = P([13, 9, 1], [40, 8, z0 - 18], (150, 124, 110),
                             attrs={"Label": "경비견 주의!\n말랑이를 훔쳐라", "LabelHeight": 6, "LabelSize": 2.2})
        f["BakeryMenuFrameA"] = P([14.5, 10.5, 0.7], [40, 8, z0 - 17.4], (150, 124, 100), "Wood")
    W[f"Zone{i + 1}"] = f
    if bakery:
        spot(f, "BakeryMenuA", "MenuBoard", 40, z0 - 18, 180)
        f["BakeryMenuPost"] = P([14, 12, 1.4], [40, 6, z0 - 18], (255, 255, 255), Transparency=1, CastShadow=False)
        f["BakeryMenuText"] = P([1, 1, 1], [40, 7.6, z0 - 16.6], (255, 255, 255), Transparency=1, CanCollide=False, CastShadow=False,
                                attrs={"Label": "장애물을 넘어\n말랑이를 만나요" if obby else "경비견 주의!\n말랑이를 훔쳐라", "LabelHeight": 0, "LabelSize": 2.4})

f = W["Zone4"]
f["EndWallBase"] = P([HALF * 2 + 12, 5, 7], [0, 2.5, end - 3], (66, 58, 88), "Basalt")
f["EndWall"] = P([HALF * 2 + 12, WALL_H + 16, 6], [0, (WALL_H + 16) / 2, end - 3], (72, 64, 96), "Basalt")
f["EndWallStripe"] = P([HALF * 2 + 12, 3, 6.8], [0, 30, end - 3], (150, 134, 186))
for k in range(9):  # 출발점에서 보이는 최종 목표 아치
    a = math.pi * k / 8
    f[f"Arch{k + 1}"] = R([13, 5, 3], [math.cos(a) * 36, 5 + math.sin(a) * 36, end + 1],
                          [(190, 150, 158), (190, 168, 140), (190, 186, 152), (150, 180, 158), (150, 172, 190)][k % 5],
                          0, math.degrees(a) + 90, CanCollide=False)
    f[f"ArchBall{k + 1}"] = B([3, 3, 3], [math.cos(a) * 36, 5 + math.sin(a) * 36, end + 2.8], (240, 226, 190), CanCollide=False)

plots = {"$className": "Folder"}
pc = [(228, 182, 196), (170, 198, 226), (182, 214, 186), (224, 202, 162), (208, 192, 232), (176, 216, 208)]
for i in range(6):
    side = -1 if i % 2 == 0 else 1; z = 44 + 78 * (i // 2); cx = side * 91
    p = {"$className": "Folder", "$attributes": {"Owner": {"Float64": 0}, "OwnerName": {"String": ""}, "Income": {"Float64": 0}}}
    p["Base"] = P([70, 1, 62], [cx, 0.5, z], hexc("CB9264"))
    p["PlotFloor"] = P([70.1, 0.5, 62.1], [cx, 0.81, z], hexc("FFF1CD"), CastShadow=False)
    p["Trim"] = P([0.2, 0.4, 61.5], [side * 55.95, 0.6, z], hexc("77C9AB"), CanCollide=False, CastShadow=False)
    for q in range(3):  # 키오스크 줄 서는 자리 표시
        p[f"Queue{q}"] = P([3.6, 0.2, 3.6], [side * (44.5 - q * 5), 0.05, z + 23], hexc("77C9AB"), CanCollide=False, CastShadow=False)
    p["SignPost"] = P([1.2, 12, 1.2], [side * 127, 6, z], (150, 124, 100), "Wood")
    p["Sign"] = P([1, 3, 20], [side * 127, 11, z], (196, 178, 156), "WoodPlanks")
    p["Front"] = P([1, 0.2, 20], [side * 49, 0.2, z], pc[i], Transparency=1, CanCollide=False)
    for k in range(10):  # 5칸씩 2줄. 1번이 앞줄 가운데(가장 많이 버는 말랑이 자리)이고 번호가 커질수록 바깥쪽
        row_, colm = divmod(k, 5); h = 1.6 + row_ * 2.4
        sx, sz = side * (64 + row_ * 13), z + (0, -1, 1, -2, 2)[colm] * 11.4
        p[f"Slot{k + 1}"] = P([7, h, 7], [sx, 1 + h / 2, sz], hexc("CB9264"), "WoodPlanks")
        p[f"SlotTop{k + 1}"] = P([7.4, 0.35, 7.4], [sx, 1 + h + 0.18, sz], hexc("77C9AB"), CanCollide=False)
    face = 90 if side > 0 else -90  # 앞면이 가운데 길을 봅니다
    if USE_MODELS:
        # ChatGPT가 디자인한 원목 가판대. 나무 몸통은 재질이 바뀌므로 Stand.client.luau가 그리고, 천막과 간판은 여기서 놓습니다.
        model(p, "ShopCounter", "MarketCloth", side * 50, z + 37, (13, 4.6, 5), face)
        c = p["ShopCounter"]; label_height = 11.5
        for q, dz in enumerate((-7.8, 7.8)): post(p, f"ShopPole{q + 1}", side * 50, z + 37 + dz, 0.9, 9)
        turn = lambda bx, by: [side * (50 + by), z + 37 + side * bx]  # Blender 자리(x, y) -> 게임 자리(x, z)
        for name, bx, by in (("MarketPOS", 2.96, 0.11), ("MarketSamples", -3.01, -0.45)):  # 계산대 위에 올림
            spot(p, name, name, *turn(bx, by), face); p[name]["$properties"]["CFrame"][1] = 4.6 + 0.5
        # 키오스크는 진열대 쪽(z가 작은 쪽)에 둡니다. 화면은 그림이고 눌리지 않습니다
        model(p, "MarketKiosk", "MarketKiosk", side * 49.2, z + 23, (3.6, 7.6, 2.4), face)
    else:
        c = P([4, 4, 12], [side * 50, 2, z + 37], (222, 206, 188), "WoodPlanks"); label_height = 7
        p["ShopCounter"] = c
        p["ShopCounterTop"] = P([5, 0.6, 13], [side * 50, 4.3, z + 37], (240, 232, 218))
        p["ShopRoof"] = R([9, 1, 17], [side * 50, 9.4, z + 37], shade(pc[i], 0.95), 0, side * 6)
        p["ShopRoofTrim"] = P([9.4, 0.8, 17.4], [side * 50, 8.8, z + 37], (250, 246, 238))
        for q, dz in enumerate((-7, 7)):
            p[f"ShopPole{q + 1}"] = P([1, 9, 1], [side * 50, 4.5, z + 37 + dz], (176, 152, 128), "Wood")
            p[f"ShopBall{q + 1}"] = B([1.8, 1.8, 1.8], [side * 50, 9.9, z + 37 + dz], pc[i], CanCollide=False)
    c["OpenShop"] = {"$className": "ProximityPrompt", "$properties": {"ActionText": "열기", "ObjectText": "상점", "RequiresLineOfSight": False, "MaxActivationDistance": 14}}
    c.setdefault("$attributes", {}).update({"Label": {"String": "상점"}, "LabelHeight": {"Float64": label_height}, "LabelSize": {"Float64": 2.4}})
    plots[f"Plot{i + 1}"] = p
W["Plots"] = plots

F = lambda v: {"Float64": v}
cfg = {"RestLength": 8, "RestRadius": 2.6, "SlipGrace": 0.15, "BaseSpeed": 22, "SpeedPerLevel": 1.2, "MaxLevel": 200,  # 속도 숫자와 실제 빠르기의 식은 src/shared/Rules.luau
      
       "ClumpSpeed": 0.62, "TugForce": 55, "SnapKick": 32, "MonsterSpeed": 1, "MonsterWake": 0.8, "MonsterReach": 6,
       # 난이도(Monsters.luau의 chaseSpeed). Easy는 처음 값이고, 속도를 MonsterHardAt 단계까지 올리는 동안 서서히 뒤의 값으로 바뀝니다
       "MonsterHardAt": 15, "MonsterFollow": 0.62, "MonsterLimitEasy": 0.82, "MonsterLimit": 0.86,
       "MonsterRushEasy": 0.9, "MonsterRush": 0.97, "MonsterCatchDistanceEasy": 34, "MonsterCatchDistance": 24,
       "ScreenShake": 1, "SpeedLines": 1, "SpeedView": 1,
       "NestRespawn": 6,  # 박스를 가져간 둥지에 새 박스가 놓이기까지(초)
       "NestRegen": 600,  # 아무도 집지 않은 박스가 다른 박스로 바뀌기까지(초). 시험할 때는 스튜디오에서 30처럼 줄여보세요.
       "MonsterJoinGap": 28, "MonsterJoinSpeed": 0.85, "AiWait": 4, "ZoneHalfWidth": HALF,
       "DayMinutes": 6, "NightMinutes": 4,  # 낮과 밤의 길이(분)
       "NightMonster": 1.05,  # 밤에 몬스터가 빨라지는 배율
       "ClockLock": -1,  # 0~24를 적으면 그 시각에 멈춤. -1이면 흐름
       "BounceLight": 1,  # 바닥에서 튕겨 올라오는 반사광 세기. 0이면 끔(Sunlight.client.luau)
       "LampPower": 1}  # 가로등과 오븐 불빛 전체 세기. 0이면 꺼지고 2면 두 배
DEV_SHOW_ALL = False  # True면 모든 사람이 도감에서 모든 말랑이를 봅니다
OWNER_FREE_COINS = True  # 게임 소유자는 코인이 무한입니다. 저장된 코인은 바뀌지 않습니다
OWNER_SHOW_ALL = True  # 게임 소유자에게만 도감을 모두 열어 줍니다(시험용). 다른 사람에게는 모은 것만 보입니다
L = lambda f: {"$path": "src/" + f}
SOUNDS = {"Click": (15675059323, 0.4, False), "Open": (15675028888, 0.35, False), "Grab": (15675055424, 0.6, False),
          "Stretch": (12222106, 0.5, False), "Slip": (12222103, 0.7, False), "MonsterWake": (9120031442, 0.7, False),
          "Heartbeat": (12221944, 0.6, False), "Wind": (15675021174, 0.5, True), "Deliver": (12222253, 0.5, False),
          "Coin": (127645268874265, 0.4, False), "Buy": (10066947742, 0.5, False), "LobbyMusic": (15675069601, 0.25, True),
          "LoadReady": (12222253, 0.5, False),  # 로딩이 끝났을 때(지금은 Deliver와 같은 소리)
          "ChaseMusic": (0, 0.5, True), "Death": (0, 0.6, False)}
proj = {"name": f"Stretch Run Squishy {VERSION}", "tree": {"$className": "DataModel",
    "ReplicatedStorage": {"$className": "ReplicatedStorage", "Shared": {"$className": "Folder", "Catalog": L("shared/Catalog.luau"),
        "Rules": L("shared/Rules.luau"), "Goals": L("shared/Goals.luau"), "News": L("shared/News.luau"), "Ranks": L("shared/Ranks.luau"), "Daily": L("shared/Daily.luau"), "Fonts": L("shared/Fonts.luau"), "Course": L("shared/Course.luau"), "Looks": L("shared/Looks.luau"), "Models": {"$path": "src/models"},
        "MallangiConfig": {"$className": "Configuration", "$attributes": {**{k: F(v) for k, v in cfg.items()}, "CurrencyName": {"String": "코인"}, "DevShowAll": {"Bool": DEV_SHOW_ALL}, "OwnerShowAll": {"Bool": OWNER_SHOW_ALL}, "OwnerFreeCoins": {"Bool": OWNER_FREE_COINS}}}}},
    "ReplicatedFirst": {"$className": "ReplicatedFirst", "Loading": {**L("loading/Loading.client.luau"), "Toy3D": L("loading/Toy3D.luau"), "Toy2D": L("loading/Toy2D.luau")}},  # 로딩창
    "ServerScriptService": {"$className": "ServerScriptService", "Mallangi": {"$className": "Folder", "Main": L("server/Main.server.luau"),
        "Carry": L("server/Carry.luau"), "Monsters": L("server/Monsters.luau"), "Shop": L("server/Shop.luau"), "Save": L("server/Save.luau"), "Tutorial": L("server/Tutorial.luau"), "Goals": L("server/Goals.luau"), "News": L("server/News.luau"), "Update": L("server/Update.luau"), "Night": L("server/Night.luau"), "Obby": L("server/Obby.luau"), "Daily": L("server/Daily.luau")}},
    "StarterPlayer": {"$className": "StarterPlayer", "$properties": {"CharacterWalkSpeed": 22},
        "StarterPlayerScripts": {"$className": "StarterPlayerScripts", "Visuals": L("client/Visuals.client.luau"),
            "Hud": L("client/Hud.client.luau"), "Avatars": L("client/Avatars.luau"), "Portrait": L("client/Portrait.luau"),
            "ModelKit": L("client/ModelKit.luau"), "OpenEffect": L("client/OpenEffect.luau"), "SoftBody": L("client/SoftBody.luau"),
            "Jelly": L("client/Jelly.luau"), "Tutorial": L("client/Tutorial.client.luau"), "Goals": L("client/Goals.client.luau"), "News": L("client/News.client.luau"), "Nametag": L("client/Nametag.client.luau"), "Stand": L("client/Stand.client.luau"), "SquishView": L("client/SquishView.client.luau"),
            "Effects": L("client/Effects.client.luau"), "Models": L("client/Models.client.luau"), "Sunlight": L("client/Sunlight.client.luau"), "DayNight": L("client/DayNight.luau"), "HomeIcon": L("client/HomeIcon.luau"), "Clock": L("client/Clock.client.luau"), "Home": L("client/Home.client.luau"), "Bag": L("client/Bag.client.luau"), "Rebirth": L("client/Rebirth.client.luau"), "MonsterView": L("client/MonsterView.luau"), "UpdateNotice": L("client/UpdateNotice.client.luau"), "ChatTag": L("client/ChatTag.client.luau"), "MeshBody": L("client/MeshBody.luau"), "DexFilter": L("client/DexFilter.client.luau"), "ObbyView": L("client/ObbyView.client.luau"), "Words": L("client/Words.luau"), "WordData": L("client/WordData.luau"), "ZoneBanner": L("client/ZoneBanner.client.luau"), "MoonBox": L("client/MoonBox.client.luau"), "Daily": L("client/Daily.client.luau"), "Chase": L("client/Chase.client.luau"), "SpeedSign": L("client/SpeedSign.client.luau"), "Wheel": L("client/Wheel.client.luau")}},
    "StarterGui": {"$className": "StarterGui", "MallangiUI": ui()},
    # 오후 햇살: 그림자가 키의 1.3배쯤 되게 함
    # 바닥이 하얗게 날아가지 않게 주변광·밝기를 한 단계 낮춤 (V7.1 파스텔 유지)
    "Lighting": {"$className": "Lighting", "$properties": {"Ambient": [0.36, 0.34, 0.36], "OutdoorAmbient": [0.46, 0.44, 0.47],
            # 조명 방식을 적지 않으면 스튜디오가 열 때마다 옛 방식으로 읽고 밝기를 두 배로 바꿉니다
            # Realistic: 해와 등의 그림자가 물체 모양 그대로 나오고 움직임을 따라갑니다. 예전 값은 Voxel, Soft(4스터드 칸 단위라 그림자가 뭉개짐)
            # 렉이 심하면 "Technology": "ShadowMap", "LightingStyle": "Soft"로 낮춥니다(해 그림자는 남음)
            "Technology": "Future", "LightingStyle": "Realistic", "PrioritizeLightingQuality": True, "GlobalShadows": True, "ShadowSoftness": 0.3,
            "Brightness": 2.1, "ClockTime": 15.5, "ExposureCompensation": -0.08, "EnvironmentDiffuseScale": 0.8, "EnvironmentSpecularScale": 0.3},
        "Calm": {"$className": "ColorCorrectionEffect", "$properties": {"Saturation": -0.08, "Contrast": 0.04, "Brightness": -0.02}},
        "Haze": {"$className": "Atmosphere", "$properties": {"Density": 0.1, "Haze": 0.4, "Glare": 0, "Color": [0.7, 0.72, 0.74], "Decay": [0.5, 0.5, 0.54]}}},
    "TextChatService": {"$className": "TextChatService", "$properties": {"ChatVersion": "TextChatService"}},  # 채팅창 칭호(ChatTag.client.luau)에 필요
    "SoundService": {"$className": "SoundService", "MallangiSounds": {"$className": "Folder",
        **{n: {"$className": "Sound", "$properties": {"SoundId": f"rbxassetid://{i}" if i else "", "Volume": v, "Looped": l}} for n, (i, v, l) in SOUNDS.items()}}},
    "Workspace": {"$className": "Workspace", "$properties": {"StreamingEnabled": False}, "World": W}}}
json.dump(proj, open("default.project.json", "w"), ensure_ascii=False, indent=1)
print(f"버전 {VERSION}. 다음 명령으로 게임 파일을 만드세요:\nrojo build default.project.json -o {GAME_FILE}")
