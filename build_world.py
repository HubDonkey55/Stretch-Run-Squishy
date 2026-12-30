# Stretch Run Squishy — 캔디·베이커리 스타일 3D 월드 & 라이팅 빌더 v3.1
# 친구 스크립트(Main/Carry/Monsters/Shop/Visuals/Hud)가 찾는 모든 이름·속성·ProximityPrompt 100% 유지!
import json, math
from build_ui import ui


def P(size, pos, color, mat="SmoothPlastic", attrs=None, **kw):
    d = {
        "$className": kw.pop("cls", "Part"),
        "$properties": {
            "Anchored": True,
            "Size": size,
            "CFrame": pos + [1, 0, 0, 0, 1, 0, 0, 0, 1],
            "Color": [round(c / 255, 4) for c in color],
            "Material": mat,
            "TopSurface": "Smooth",
            "BottomSurface": "Smooth",
            **kw,
        },
    }
    if attrs:
        d["$attributes"] = {
            k: ({"String": v} if isinstance(v, str) else {"Float64": v})
            for k, v in attrs.items()
        }
    return d


def Sphere(size, pos, color, mat="SmoothPlastic", **kw):
    d = P(size, pos, color, mat, **kw)
    d["Mesh"] = {"$className": "SpecialMesh", "$properties": {"MeshType": "Sphere"}}
    return d


def R(size, pos, color, ry, rz, mat="SmoothPlastic", **kw):  # 기울인 장식
    d = P(size, pos, color, mat, **kw)
    a, b = math.radians(ry), math.radians(rz)
    ca, sa, cb, sb = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
    d["$properties"]["CFrame"] = pos + [
        round(v, 5)
        for v in (ca * cb, -ca * sb, sa, sb, cb, 0, -sa * cb, sa * sb, ca)
    ]
    return d


def candy_tree(f, prefix, x, z, trunk_h, scale, leaf_col, solid):
    """네모 상자 나무 대신 둥근 줄기 + 폭신한 솜사탕 구름 잎 3단 나무."""
    k = scale
    trunk = P(
        [2.2 * k, trunk_h, 2.2 * k],
        [x, trunk_h / 2, z],
        (168, 114, 76),
        "Wood",
        CanCollide=solid,
    )
    trunk["Mesh"] = {"$className": "SpecialMesh", "$properties": {"MeshType": "Cylinder"}}
    # Cylinder는 X축 기본이므로 그대로 세운 둥근 기둥은 SpecialMesh 대신 R(90) 또는 Sphere-capped 기둥 사용
    del trunk["Mesh"]
    f[prefix] = R([trunk_h, 2.3 * k, 2.3 * k], [x, trunk_h / 2, z], (168, 114, 76), 0, 90, "Wood", CanCollide=solid)
    f[prefix]["$properties"]["Shape"] = "Cylinder"
    lt = tuple(min(255, int(c + (255 - c) * 0.25)) for c in leaf_col)
    f[prefix + "PuffA"] = Sphere([10 * k, 7.6 * k, 10 * k], [x, trunk_h + 2.2 * k, z], leaf_col, "SmoothPlastic", CanCollide=False)
    f[prefix + "PuffB"] = Sphere([7.6 * k, 6.2 * k, 7.6 * k], [x - 3.0 * k, trunk_h + 0.8 * k, z + 1.8 * k], lt, "SmoothPlastic", CanCollide=False)
    f[prefix + "PuffC"] = Sphere([7.0 * k, 5.8 * k, 7.0 * k], [x + 2.9 * k, trunk_h + 1.2 * k, z - 1.6 * k], lt, "SmoothPlastic", CanCollide=False)
    f[prefix + "PuffTop"] = Sphere([6.0 * k, 5.2 * k, 6.0 * k], [x, trunk_h + 5.0 * k, z], lt, "SmoothPlastic", CanCollide=False)


def border(size, pos):
    return P(size, pos, (255, 255, 255), Transparency=1, CastShadow=False)


def checker(f, z0, length, half, color, mat):
    light = tuple(min(255, int(c + (255 - c) * 0.16)) for c in color)
    n = 0
    for r in range(length // 20):
        for c in range(half // 10):
            if (r + c) % 2 == 0:
                n += 1
                f[f"Tile{n}"] = P(
                    [20, 0.1, 20],
                    [-half + 10 + c * 20, 0.02, z0 - 10 - r * 20],
                    light,
                    mat,
                    CanCollide=False,
                    CastShadow=False,
                )


HALF, LOBBY_HALF, LOBBY_LEN, ZONE_LEN, OUT = 100, 150, 240, 120, 900
PLUM = (58, 18, 48)
CREAM = (255, 248, 227)
PINK = (255, 134, 171)
PINK_LT = (255, 190, 212)
MINT = (89, 196, 141)
GOLD = (255, 205, 86)
SKY = (120, 205, 255)

W = {"$className": "Folder"}
Z = [
    ("말랑 언덕", (142, 218, 138), "Grass", (98, 174, 96)),
    ("버터 사막", (252, 220, 142), "Sand", (232, 178, 86)),
    ("빙수 벌판", (206, 238, 252), "Snow", (128, 196, 232)),
    ("별빛 땅", (118, 94, 192), "Slate", (74, 54, 136)),
]

# --- 로비 바닥 + 파스텔 길 + 가로등 + 환영 아치 ---
W["Lobby"] = P([OUT, 4, LOBBY_LEN + 200], [0, -2, (LOBBY_LEN + 200) / 2], (255, 232, 178))
deco = {"$className": "Folder"}
checker(deco, LOBBY_LEN, LOBBY_LEN, LOBBY_HALF, (255, 232, 178), "SmoothPlastic")

# 도로 양옆 파스텔 연석 + 둥근 가로등
for s, tag in ((-1, "L"), (1, "R")):
    deco[f"Curb{tag}"] = P([2.4, 0.7, LOBBY_LEN], [s * 23.2, 0.35, LOBBY_LEN / 2], PINK_LT, "SmoothPlastic", CanCollide=False)
    for k, lz in enumerate((24, 90, 156, 216)):
        deco[f"LampPole{tag}{k}"] = P([1.0, 11, 1.0], [s * 25.5, 5.5, lz], CREAM, "SmoothPlastic", CanCollide=False)
        deco[f"LampBase{tag}{k}"] = P([2.6, 1.2, 2.6], [s * 25.5, 0.6, lz], PLUM, "SmoothPlastic", CanCollide=False)
        deco[f"LampOrb{tag}{k}"] = Sphere([3.2, 3.2, 3.2], [s * 25.5, 11.8, lz], (255, 240, 175), "Neon", CanCollide=False)

# 로비 → 1구역 환영 캔디 아치 (시선을 자연스럽게 1구역·무지개 별로 유도!)
arch_cols = [PINK, (255, 200, 110), (255, 242, 140), (140, 232, 165), SKY]
for s, tag in ((-1, "L"), (1, "R")):
    deco[f"WelcomePillar{tag}"] = P([5, 22, 5], [s * 28, 11, 6], CREAM, "SmoothPlastic", CanCollide=False)
    deco[f"WelcomeBase{tag}"] = P([7.6, 2.2, 7.6], [s * 28, 1.1, 6], PINK, "SmoothPlastic", CanCollide=False)
    deco[f"WelcomeRing{tag}"] = P([6.0, 2.0, 6.0], [s * 28, 18, 6], GOLD, "SmoothPlastic", CanCollide=False)
for k in range(7):
    a = math.pi * k / 6
    deco[f"WelcomeArch{k+1}"] = R(
        [13, 4.4, 4.4],
        [math.cos(a) * 28, 22 + math.sin(a) * 20, 6],
        arch_cols[k % 5],
        0,
        math.degrees(a) + 90,
        "SmoothPlastic",
        CanCollide=False,
    )
deco["WelcomeTopStar"] = Sphere([6, 6, 6], [0, 44.5, 6], (255, 242, 145), "Neon", CanCollide=False)

# 경계 밖 파스텔 솜사탕 나무 + 작은 꽃 점장식
leaf_palette = ((255, 168, 202), (142, 222, 148), (255, 214, 134), (168, 220, 255))
for j, (x, z) in enumerate(
    ((-185, 40), (190, 70), (-200, 130), (205, 160), (-180, 215), (185, 230), (-60, 275), (70, 285), (0, 300))
):
    candy_tree(deco, f"Tree{j}", x, z, 13, 1.7, leaf_palette[j % 4], False)

for j, (fx, fz) in enumerate(((-40, 25), (38, 35), (-34, 96), (36, 128), (-42, 175), (42, 192))):
    deco[f"FlowerStem{j}"] = Sphere([3.0, 1.2, 3.0], [fx, 0.4, fz], (255, 190, 214) if j % 2 == 0 else (255, 242, 160), "SmoothPlastic", CanCollide=False)
    deco[f"FlowerCore{j}"] = Sphere([1.3, 1.0, 1.3], [fx, 0.75, fz], GOLD if j % 2 == 0 else PINK, "SmoothPlastic", CanCollide=False)

W["LobbyDeco"] = deco
W["Road"] = P([44, 0.2, LOBBY_LEN], [0, 0.1, LOBBY_LEN / 2], CREAM)

# 마시멜로 스폰 패드
W["Spawn"] = P(
    [16, 1, 16],
    [0, 0.3, 60],
    PINK,
    cls="SpawnLocation",
    Neutral=True,
    Duration=0,
)
deco["SpawnRim"] = P([20, 0.55, 20], [0, 0.15, 60], CREAM, "SmoothPlastic", CanCollide=False)
deco["SpawnRing"] = Sphere([14, 0.7, 14], [0, 0.55, 60], PINK_LT, "SmoothPlastic", CanCollide=False)

# 투명 경계벽 (기존 동일)
b = {"$className": "Folder"}
end = -ZONE_LEN * 4
H = 60
b["Back"] = border([LOBBY_HALF * 2, H, 2], [0, H / 2, LOBBY_LEN + 1])
b["End"] = border([HALF * 2, H, 2], [0, H / 2, end - 1])
for s, n in ((-1, "L"), (1, "R")):
    b["Lobby" + n] = border([2, H, LOBBY_LEN], [s * (LOBBY_HALF + 1), H / 2, LOBBY_LEN / 2])
    b["Front" + n] = border([LOBBY_HALF - HALF, H, 2], [s * (LOBBY_HALF + HALF) / 2, H / 2, -1])
    b["Zones" + n] = border([2, H, -end], [s * (HALF + 1), H / 2, end / 2])
W["Boundary"] = b

# --- 4개 구역 디자인 업그레이드 ---
zone_accent = [MINT, GOLD, SKY, (190, 148, 255)]
for i, (name, col, mat, dark) in enumerate(Z):
    z0 = -ZONE_LEN * i
    f = {"$className": "Folder"}
    tail = 300 if i == 3 else 0
    f["Ground"] = P([OUT, 4, ZONE_LEN + tail], [0, -2, z0 - (ZONE_LEN + tail) / 2], col, mat)
    checker(f, z0, ZONE_LEN, HALF, col, mat)
    f["Line"] = P([HALF * 2, 0.22, 3.6], [0, 0.12, z0 - 1.8], CREAM, CanCollide=False)
    f["LineAccent"] = P([HALF * 2, 0.26, 1.4], [0, 0.14, z0 - 1.8], zone_accent[i], CanCollide=False)

    # 프레임 씌운 캔디 구역 표지판 (Sign 이름 & Label 속성 유지!)
    f["SignPost"] = P([1.6, 8.6, 1.6], [-34, 4.3, z0 - 4], PLUM, "SmoothPlastic")
    f["SignFrame"] = P([15.4, 7.2, 1.4], [-34, 10, z0 - 4.05], PLUM, "SmoothPlastic", CanCollide=False)
    f["SignRibbon"] = P([15.6, 1.5, 1.6], [-34, 13.4, z0 - 4.0], zone_accent[i], "SmoothPlastic", CanCollide=False)
    f["Sign"] = P(
        [14, 6, 1],
        [-34, 10, z0 - 4],
        CREAM,
        "SmoothPlastic",
        attrs={"Label": f"{i+1}구역 · {name}", "LabelHeight": 5, "LabelSize": 3},
    )

    f["Den"] = P([20, 1, 20], [0, 0.5, z0 - 104], dark)
    f["DenRim"] = P([23, 0.6, 23], [0, 0.3, z0 - 104], CREAM, CanCollide=False)
    for j, nx in enumerate((-58, 0, 58)):
        nz = z0 - (84 if nx else 78)
        f[f"Nest{j+1}"] = P([13, 1.4, 13], [nx, 0.7, nz], (218, 158, 98), "Wood")
        f[f"NestRim{j+1}"] = Sphere([15.2, 1.3, 15.2], [nx, 0.65, nz], CREAM, "SmoothPlastic", CanCollide=False)

    spots = [
        (-80, -30, 1), (82, -42, 1), (-30, -52, 1), (40, -28, 1), (-84, -66, 1),
        (-150, -30, 2), (160, -60, 2), (-190, -90, 2.4), (200, -20, 2.4), (-240, -55, 3), (250, -95, 3),
    ]
    for j, (dx, dz, k) in enumerate(spots):
        n = f"Deco{j+1}"
        h = (7 + j % 4 * 2) * k
        solid = abs(dx) < HALF and i != 3
        if i == 0:
            candy_tree(f, n, dx, z0 + dz, h, k, ((102, 208, 112), (255, 178, 208), (138, 224, 126))[j % 3], solid)
        elif i == 1:
            # 꿀 버터 팬케이크 단층 모래 언덕 + 시럽 캡
            for q in range(3):
                sz = (12.5 - q * 3.8) * k
                f[n + "abc"[q]] = Sphere(
                    [sz, h * 0.42, sz],
                    [dx, h * 0.14 + q * h * 0.25, z0 + dz],
                    (255, 228 - q * 16, 108),
                    "SmoothPlastic",
                    CanCollide=solid,
                )
            f[n + "Syrup"] = Sphere([5.2 * k, 1.6 * k, 5.2 * k], [dx, h * 0.80, z0 + dz], (235, 152, 52), "SmoothPlastic", CanCollide=False)
        elif i == 2:
            # 빙수 눈더미 + 반짝이는 얼음 결정
            f[n + "Base"] = Sphere([10 * k, 5.5 * k, 10 * k], [dx, 1.8 * k, z0 + dz], (242, 250, 255), "Snow", CanCollide=solid)
            for q, (a, c) in enumerate(((0, -14), (40, 12), (80, 4))):
                f[n + "abc"[q]] = R(
                    [3 * k, h * (1.6 - q * 0.32), 3 * k],
                    [dx + (q - 1) * 3 * k, h * 0.65, z0 + dz],
                    (158, 226, 255),
                    a,
                    c,
                    "Ice",
                    CanCollide=solid,
                )
        else:
            f[n] = R([9.5 * k, 5.6 * k, 9.5 * k], [dx, 14 + j % 5 * 3 * k, z0 + dz], (102, 80, 178), j * 30, 14, "Slate", CanCollide=solid)
            f[n + "Star"] = Sphere([3.6 * k, 3.6 * k, 3.6 * k], [dx, 14 + j % 5 * 3 * k + 6.5 * k, z0 + dz], (255, 240, 136), "Neon", CanCollide=False)
    W[f"Zone{i+1}"] = f

# 4구역 거대 파스텔 무지개 별문 (더 촘촘하고 매끄럽게 13조각 + 받침 기둥)
f = W["Zone4"]
rainbow = [(255, 134, 171), (255, 192, 98), (255, 240, 128), (132, 232, 162), (122, 206, 255), (192, 146, 255)]
for s, tag in ((-1, "L"), (1, "R")):
    f[f"ArchBase{tag}"] = P([22, 18, 22], [s * 80, 9, end - 70], CREAM, "SmoothPlastic", CanCollide=False)
    f[f"ArchCap{tag}"] = P([25, 4, 25], [s * 80, 19, end - 70], GOLD, "SmoothPlastic", CanCollide=False)
for k in range(13):
    a = math.pi * k / 12
    f[f"Arch{k+1}"] = R(
        [24, 10, 9],
        [math.cos(a) * 80, 12 + math.sin(a) * 90, end - 70],
        rainbow[k % len(rainbow)],
        0,
        math.degrees(a) + 90,
        "Neon",
        CanCollide=False,
    )

# --- 플레이어 진열대(Plots) + 딸기크림 베이커리 상점 가판대 ---
plots = {"$className": "Folder"}
pc = [(255, 142, 178), (138, 206, 246), (168, 224, 132), (255, 194, 118), (194, 164, 242), (128, 222, 202)]
for i in range(6):
    side = -1 if i % 2 == 0 else 1
    z = 50 + 70 * (i // 2)
    cx = side * 92
    p = {
        "$className": "Folder",
        "$attributes": {"Owner": {"Float64": 0}, "OwnerName": {"String": ""}, "Income": {"Float64": 0}},
    }
    p["Base"] = P([56, 1, 46], [cx, 0.5, z], pc[i])
    p["BaseTrim"] = P([58, 0.55, 48], [cx, 0.25, z], CREAM, CanCollide=False)
    p["SignFrame"] = P([1.4, 3.8, 21.4], [side * 119.1, 8, z], PLUM, CanCollide=False)
    p["Sign"] = P([1, 3, 20], [side * 119, 8, z], CREAM)
    p["Front"] = P([1, 0.2, 20], [side * 58, 0.2, z], pc[i], Transparency=1, CanCollide=False)
    for k in range(12):
        row_, colm = divmod(k, 4)
        h = 1.6 + row_ * 1.6
        sx, sz = side * (78 + row_ * 15), z - 16.5 + colm * 11
        p[f"Slot{k+1}"] = P([6, h, 6], [sx, 1 + h / 2, sz], CREAM)
        p[f"SlotTrim{k+1}"] = P([6.8, 0.45, 6.8], [sx, 1 + h - 0.15, sz], GOLD if row_ == 2 else pc[i], CanCollide=False)

    # 딸기크림 베이커리 상점 가판대 (ShopCounter/OpenShop + Label 속성 100% 보존!)
    c = P([4, 4, 12], [side * 61, 2, z + 30], MINT)
    c["OpenShop"] = {
        "$className": "ProximityPrompt",
        "$properties": {"ActionText": "열기", "ObjectText": "상점", "RequiresLineOfSight": False, "MaxActivationDistance": 14},
    }
    c["$attributes"] = {"Label": {"String": "상점"}, "LabelHeight": {"Float64": 7}, "LabelSize": {"Float64": 2.4}}
    p["ShopCounter"] = c
    p["ShopTop"] = P([4.8, 0.6, 13.0], [side * 61, 4.2, z + 30], CREAM, CanCollide=False)
    p["ShopTrim"] = P([4.2, 0.5, 12.2], [side * 61, 0.25, z + 30], PLUM, CanCollide=False)
    p["ShopRoof"] = P([8, 1, 16], [side * 61, 9, z + 30], PINK, CanCollide=False)
    for s_idx in range(5):
        p[f"ShopStripe{s_idx+1}"] = P(
            [8.2, 1.15, 1.8],
            [side * 61, 9.05, z + 30 - 6.4 + s_idx * 3.2],
            CREAM if s_idx % 2 == 0 else PINK_LT,
            CanCollide=False,
        )
    for q, dz in enumerate((-7, 7)):
        p[f"ShopPole{q+1}"] = P([1, 9, 1], [side * 61, 4.5, z + 30 + dz], CREAM, CanCollide=False)
        p[f"ShopBulb{q+1}"] = Sphere([1.4, 1.4, 1.4], [side * 61 - side * 3.6, 8.2, z + 30 + dz], (255, 240, 175), "Neon", CanCollide=False)
    plots[f"Plot{i+1}"] = p
W["Plots"] = plots

F = lambda v: {"Float64": v}
cfg = {
    "RestLength": 8, "RestRadius": 2.6, "SlipGrace": 0.15,
    "BaseSpeed": 22, "SpeedPerLevel": 1.2, "MaxLevel": 25,
    "ClumpSpeed": 0.62, "TugForce": 55, "SnapKick": 32,
    "MonsterSpeed": 1, "MonsterWake": 0.8, "MonsterReach": 6,
    "NestRespawn": 6, "AiWait": 4, "ZoneHalfWidth": HALF,
}
L = lambda f: {"$path": "src/" + f}
proj = {
    "name": "MallangiStage2",
    "tree": {
        "$className": "DataModel",
        "ReplicatedStorage": {
            "$className": "ReplicatedStorage",
            "Shared": {
                "$className": "Folder",
                "Catalog": L("shared/Catalog.luau"),
                "Rules": L("shared/Rules.luau"),
                "Looks": L("shared/Looks.luau"),
                "MallangiConfig": {
                    "$className": "Configuration",
                    "$attributes": {**{k: F(v) for k, v in cfg.items()}, "CurrencyName": {"String": "코인"}},
                },
            },
        },
        "ServerScriptService": {
            "$className": "ServerScriptService",
            "Mallangi": {
                "$className": "Folder",
                "Main": L("server/Main.server.luau"),
                "Carry": L("server/Carry.luau"),
                "Monsters": L("server/Monsters.luau"),
                "Shop": L("server/Shop.luau"),
            },
        },
        "StarterPlayer": {
            "$className": "StarterPlayer",
            "$properties": {"CharacterWalkSpeed": 22},
            "StarterPlayerScripts": {
                "$className": "StarterPlayerScripts",
                "Visuals": L("client/Visuals.client.luau"),
                "Hud": L("client/Hud.client.luau"),
                "Avatars": L("client/Avatars.luau"),
            },
        },
        "StarterGui": {"StarterGui": None, "$className": "StarterGui", "MallangiUI": ui()},
        "Lighting": {
            "$className": "Lighting",
            "$properties": {
                "Ambient": [0.64, 0.57, 0.62],
                "OutdoorAmbient": [0.74, 0.68, 0.72],
                "Brightness": 2.4,
                "ClockTime": 14.2,
                "GlobalShadows": True,
                "EnvironmentDiffuseScale": 0.75,
                "EnvironmentSpecularScale": 0.45,
            },
            "Atmosphere": {
                "$className": "Atmosphere",
                "$properties": {
                    "Density": 0.24,
                    "Offset": 0.15,
                    "Color": [1.0, 0.94, 0.88],
                    "Decay": [1.0, 0.82, 0.76],
                    "Glare": 0.15,
                    "Haze": 0.8,
                },
            },
            "Bloom": {
                "$className": "BloomEffect",
                "$properties": {"Intensity": 0.35, "Size": 18, "Threshold": 1.35},
            },
            "ColorGrade": {
                "$className": "ColorCorrectionEffect",
                "$properties": {
                    "Brightness": 0.03,
                    "Contrast": 0.08,
                    "Saturation": 0.18,
                    "TintColor": [1.0, 0.98, 0.95],
                },
            },
            "SunRays": {
                "$className": "SunRaysEffect",
                "$properties": {"Intensity": 0.06, "Spread": 0.8},
            },
        },
        "Workspace": {
            "$className": "Workspace",
            "$properties": {"StreamingEnabled": False},
            "World": W,
        },
    },
}
# remove accidental StarterGui key
del proj["tree"]["StarterGui"]["StarterGui"]
json.dump(proj, open("default.project.json", "w"), ensure_ascii=False, indent=1)
