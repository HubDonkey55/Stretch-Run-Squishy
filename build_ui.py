# Stretch Run Squishy — PC 로블록스용 캔디·베이커리 테마 UI (StarterGui > MallangiUI)
# 친구 스크립트(src/client/Hud.client.luau)가 이름으로 찾는 모든 Name/경로를 100% 그대로 유지합니다.
# 수정 후:
#   python3 build_world.py
#   rojo build default.project.json -o MallangiStage2.rbxlx


def U(sx, ox, sy, oy):
    return {"UDim2": [[sx, ox], [sy, oy]]}


def UD(s, o):
    return {"UDim": [s, o]}


def rgb(hex_str):
    h = hex_str.lstrip("#")
    return [round(int(h[i : i + 2], 16) / 255.0, 4) for i in (0, 2, 4)]


# 확정 컬러 팔레트 (Catalog.luau / Looks.luau / 나노바나나 시안 일치)
CREAM = rgb("#FFF8E3")
CREAM_SOFT = rgb("#FFFDF6")
CREAM_DARK = rgb("#F2DEC0")
PLUM = rgb("#3A1230")
PLUM_CARD = rgb("#3A1632")
PLUM_DEEP = rgb("#280C22")
GREEN = rgb("#59C48D")
GREEN_LT = rgb("#82E8B0")
RED = rgb("#F0422F")
RED_LT = rgb("#FF7664")
SKY = rgb("#78CDFF")
SKY_LT = rgb("#AEE4FF")
GOLD = rgb("#FFBE3C")
GOLD_LT = rgb("#FFE680")
LIME = rgb("#6EFF6E")
WHITE = [1, 1, 1]
PEACH = rgb("#FFD5A2")
MUTED = rgb("#ECE4F0")

FONT_BOLD = {
    "Font": {
        "family": "rbxasset://fonts/families/GothamSSm.json",
        "weight": "Bold",
        "style": "Normal",
    }
}
FONT_HEAVY = {
    "Font": {
        "family": "rbxasset://fonts/families/FredokaOne.json",
        "weight": "Regular",
        "style": "Normal",
    }
}


def corner(r=16, scale=0):
    return {"$className": "UICorner", "$properties": {"CornerRadius": UD(scale, r)}}


def stroke(color=PLUM, thickness=3, mode="Border"):
    return {
        "$className": "UIStroke",
        "$properties": {
            "Color": color,
            "Thickness": thickness,
            "ApplyStrokeMode": mode,
            "LineJoinMode": "Round",
        },
    }


def grad(top_c, bot_c, rot=90):
    return {
        "$className": "UIGradient",
        "$properties": {
            "Color": {
                "ColorSequence": {
                    "keypoints": [
                        {"time": 0, "color": top_c},
                        {"time": 1, "color": bot_c},
                    ]
                }
            },
            "Rotation": rot,
        },
    }


def pad(l=0, r=0, t=0, b=0):
    return {
        "$className": "UIPadding",
        "$properties": {
            "PaddingLeft": UD(0, l),
            "PaddingRight": UD(0, r),
            "PaddingTop": UD(0, t),
            "PaddingBottom": UD(0, b),
        },
    }


def limit(x, y):
    return {"$className": "UISizeConstraint", "$properties": {"MaxSize": [x, y]}}


def E(cls, pos, size, children=None, **p):
    props = {"Position": pos, "Size": size, "BorderSizePixel": 0}
    props.update(p)
    d = {"$className": cls, "$properties": props}
    if children:
        d.update(children)
    return d


def T(cls, pos, size, text, ts=18, children=None, **p):
    base = {
        "Text": text,
        "TextSize": ts,
        "TextColor3": PLUM,
        "FontFace": FONT_BOLD,
    }
    if cls == "TextLabel":
        base["BackgroundTransparency"] = 1
    else:
        base["BackgroundColor3"] = CREAM
        base["AutoButtonColor"] = True
    base.update(p)
    return E(cls, pos, size, children, **base)


def candy_button(pos, size, caption, top_c, bot_c, ts=20, extra=None, text_color=WHITE, rad=16):
    kids = {
        "Corner": corner(rad),
        "Outline": stroke(PLUM, 3.5),
        "Shade": grad(top_c, bot_c, 90),
        "Gloss": E(
            "Frame",
            U(0.08, 0, 0, 4),
            U(0.84, 0, 0.28, 0),
            {"Corner": corner(999)},
            BackgroundColor3=WHITE,
            BackgroundTransparency=0.68,
            ZIndex=2,
            Active=False,
        ),
    }
    if extra:
        kids.update(extra)
    return T(
        "TextButton",
        pos,
        size,
        caption,
        ts,
        kids,
        BackgroundColor3=bot_c,
        TextColor3=text_color,
        TextStrokeColor3=PLUM,
        TextStrokeTransparency=0,
        ZIndex=3,
    )


def row(order, name, detail, buttons):
    kids = {
        "Corner": corner(18),
        "Outline": stroke(PLUM, 3),
        "Shade": grad(CREAM_SOFT, CREAM_DARK if not buttons else rgb("#E5FAEE"), 90),
        "Title": T(
            "TextLabel",
            U(0, 16, 0, 10),
            U(0.56, 0, 0, 28),
            name,
            20,
            TextXAlignment="Left",
            TextColor3=PLUM,
            ZIndex=6,
        ),
        "Detail": T(
            "TextLabel",
            U(0, 16, 0, 42),
            U(0.56, 0, 0, 32),
            detail,
            15,
            TextXAlignment="Left",
            TextColor3=rgb("#5A344E"),
            TextWrapped=True,
            ZIndex=6,
        ),
    }
    if buttons:
        kids["BuyOne"] = candy_button(
            U(1, -184, 0.5, -28),
            U(0, 84, 0, 56),
            "+1",
            GREEN_LT,
            GREEN,
            16,
            rad=14,
        )
        kids["BuyMax"] = candy_button(
            U(1, -92, 0.5, -28),
            U(0, 84, 0, 56),
            "최대",
            GOLD_LT,
            GOLD,
            16,
            rad=14,
        )
    return E(
        "Frame",
        U(0, 0, 0, 0),
        U(1, -8, 0, 86),
        kids,
        BackgroundColor3=CREAM_SOFT if not buttons else rgb("#E5FAEE"),
        LayoutOrder=order,
        ZIndex=5,
    )


def ui():
    # --- 상점 모달 (ShopPanel) ---
    speed = row(1, "속도 올리기", "달리기 속도가 빨라져요", True)
    shop = {
        "SizeLimit": limit(600, 440),
        "Corner": corner(26),
        "Outline": stroke(PLUM, 4.5),
        "HeaderBand": E(
            "Frame",
            U(0, 10, 0, 10),
            U(1, -20, 0, 56),
            {
                "Corner": corner(18),
                "Outline": stroke(PLUM, 3),
                "Shade": grad(GOLD_LT, GOLD, 90),
            },
            BackgroundColor3=GOLD,
            ZIndex=5,
        ),
        "Title": T(
            "TextLabel",
            U(0, 26, 0, 14),
            U(0.4, 0, 0, 48),
            "상점",
            26,
            TextXAlignment="Left",
            TextColor3=PLUM,
            ZIndex=6,
        ),
        "Coins": T(
            "TextLabel",
            U(0.4, 0, 0, 14),
            U(0.6, -86, 0, 48),
            "0 코인",
            22,
            TextXAlignment="Right",
            TextColor3=WHITE,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0,
            ZIndex=6,
        ),
        "Close": candy_button(
            U(1, -60, 0, 15),
            U(0, 46, 0, 46),
            "X",
            RED_LT,
            RED,
            22,
            rad=14,
        ),
        "List": E(
            "ScrollingFrame",
            U(0, 14, 0, 76),
            U(1, -28, 1, -90),
            {
                "Layout": {
                    "$className": "UIListLayout",
                    "$properties": {"SortOrder": "LayoutOrder", "Padding": UD(0, 10)},
                },
                "Speed": speed,
                "Slot2": row(2, "빈 칸 (준비 중)", "새 상품 자리", False),
                "Slot3": row(3, "빈 칸 (준비 중)", "새 상품 자리", False),
            },
            BackgroundTransparency=1,
            ScrollBarThickness=6,
            ScrollBarImageColor3=PLUM,
            CanvasSize=U(0, 0, 0, 0),
            AutomaticCanvasSize="Y",
            ZIndex=5,
        ),
    }

    # --- 말랑이 도감 모달 (IndexPanel · 4x3 PC 최적화) ---
    cell = E(
        "Frame",
        U(0, 0, 0, 0),
        U(0, 140, 0, 162),
        {
            "Corner": corner(18),
            "Outline": stroke(PLUM, 3),
            "Shade": grad(WHITE, CREAM, 90),
            "Picture": E(
                "Frame",
                U(0.5, 0, 0, 10),
                U(0, 68, 0, 56),
                {
                    "Corner": corner(999),
                    "Outline": stroke(PLUM, 2.5),
                    "Gloss": E(
                        "Frame",
                        U(0.2, 0, 0, 6),
                        U(0.45, 0, 0.25, 0),
                        {"Corner": corner(999)},
                        BackgroundColor3=WHITE,
                        BackgroundTransparency=0.55,
                        ZIndex=7,
                    ),
                },
                AnchorPoint=[0.5, 0],
                BackgroundColor3=rgb("#887B94"),
                ZIndex=6,
            ),
            "Title": T(
                "TextLabel",
                U(0, 4, 0, 72),
                U(1, -8, 0, 22),
                "이름",
                14,
                TextColor3=PLUM,
                TextScaled=False,
                ZIndex=6,
            ),
            "Rarity": T(
                "TextLabel",
                U(0.5, 0, 0, 96),
                U(0, 60, 0, 20),
                "등급",
                12,
                {"Corner": corner(999), "Outline": stroke(PLUM, 1.5)},
                AnchorPoint=[0.5, 0],
                BackgroundTransparency=0,
                BackgroundColor3=CREAM_DARK,
                TextColor3=PLUM,
                ZIndex=6,
            ),
            "Detail": T(
                "TextLabel",
                U(0, 4, 0, 118),
                U(1, -8, 0, 38),
                "설명",
                13,
                TextColor3=rgb("#289456"),
                TextWrapped=True,
                ZIndex=6,
            ),
        },
        BackgroundColor3=CREAM_SOFT,
        Visible=False,
        ZIndex=5,
    )
    index = {
        "SizeLimit": limit(680, 520),
        "Corner": corner(26),
        "Outline": stroke(PLUM, 4.5),
        "HeaderBand": E(
            "Frame",
            U(0, 10, 0, 10),
            U(1, -20, 0, 56),
            {
                "Corner": corner(18),
                "Outline": stroke(PLUM, 3),
                "Shade": grad(GOLD_LT, GOLD, 90),
            },
            BackgroundColor3=GOLD,
            ZIndex=5,
        ),
        "Title": T(
            "TextLabel",
            U(0, 26, 0, 14),
            U(1, -96, 0, 48),
            "말랑이 도감",
            26,
            TextXAlignment="Left",
            TextColor3=PLUM,
            ZIndex=6,
        ),
        "Close": candy_button(
            U(1, -60, 0, 15),
            U(0, 46, 0, 46),
            "X",
            RED_LT,
            RED,
            22,
            rad=14,
        ),
        "List": E(
            "ScrollingFrame",
            U(0, 14, 0, 76),
            U(1, -28, 1, -90),
            {
                "Layout": {
                    "$className": "UIGridLayout",
                    "$properties": {
                        "SortOrder": "LayoutOrder",
                        "CellSize": U(0.25, -10, 0, 162),
                        "CellPadding": U(0, 10, 0, 10),
                    },
                }
            },
            BackgroundTransparency=1,
            ScrollBarThickness=6,
            ScrollBarImageColor3=PLUM,
            CanvasSize=U(0, 0, 0, 0),
            AutomaticCanvasSize="Y",
            ZIndex=5,
        ),
        "Template": cell,
    }

    # --- PC 좌측 하단 스탯 + 좌측 중단 상점/도감 버튼 ---
    hud = {
        "ShopButton": candy_button(
            U(0, 20, 0.5, -62),
            U(0, 156, 0, 56),
            "상점",
            GREEN_LT,
            GREEN,
            22,
            rad=16,
        ),
        "IndexButton": candy_button(
            U(0, 20, 0.5, 6),
            U(0, 156, 0, 56),
            "도감",
            SKY_LT,
            SKY,
            22,
            {
                "Badge": T(
                    "TextLabel",
                    U(1, -14, 0, -12),
                    U(0, 30, 0, 30),
                    "1",
                    15,
                    {
                        "Corner": corner(999),
                        "Outline": stroke(PLUM, 2.5),
                        "Shade": grad(RED_LT, RED, 90),
                    },
                    BackgroundTransparency=0,
                    BackgroundColor3=RED,
                    TextColor3=WHITE,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    Visible=False,
                    ZIndex=6,
                )
            },
            rad=16,
        ),
        "Stats": E(
            "Frame",
            U(0, 20, 1, -144),
            U(0, 290, 0, 124),
            {
                "Corner": corner(20),
                "Outline": stroke(PLUM, 4),
                "Shade": grad(rgb("#5B2349"), PLUM_DEEP, 90),
                "Pad": pad(16, 14, 10, 10),
                "Speed": T(
                    "TextLabel",
                    U(0, 0, 0, 0),
                    U(1, 0, 0, 30),
                    "속도 22",
                    22,
                    TextXAlignment="Left",
                    TextColor3=CREAM,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=3,
                ),
                "Coins": T(
                    "TextLabel",
                    U(0, 0, 0, 32),
                    U(1, 0, 0, 44),
                    "0 코인",
                    34,
                    TextXAlignment="Left",
                    TextColor3=LIME,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=3,
                ),
                "PerSecond": T(
                    "TextLabel",
                    U(0, 0, 0, 78),
                    U(1, 0, 0, 24),
                    "초당 +0",
                    17,
                    TextXAlignment="Left",
                    TextColor3=rgb("#C8FFD3"),
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=3,
                ),
            },
            BackgroundColor3=PLUM_CARD,
            ZIndex=2,
        ),
    }

    mid = {
        "AnchorPoint": [0.5, 0.5],
        "BackgroundColor3": CREAM,
        "Visible": False,
        "Active": True,
        "ZIndex": 5,
    }

    def seg(c, z=1):
        return E(
            "Frame",
            U(0, 0, 0, 0),
            U(0, 0, 1, 0),
            {"Corner": corner(999)},
            BackgroundColor3=c,
            ZIndex=z,
        )

    return {
        "$className": "ScreenGui",
        "$properties": {"ResetOnSpawn": False, "ZIndexBehavior": "Sibling"},
        "Hud": E("Frame", U(0, 0, 0, 0), U(1, 0, 1, 0), hud, BackgroundTransparency=1),
        "StretchBar": E(
            "Frame",
            U(0.5, 0, 0, 18),
            U(0.42, 0, 0, 30),
            {
                "SizeLimit": limit(480, 30),
                "Corner": corner(999),
                "Outline": stroke(PLUM, 4),
                "Good": seg(GREEN, 1),
                "Danger": seg(RED, 2),
                "Needle": E(
                    "Frame",
                    U(0, 0, 0.5, 0),
                    U(0, 20, 1.55, 0),
                    {"Corner": corner(10), "Outline": stroke(PLUM, 3)},
                    AnchorPoint=[0.5, 0.5],
                    BackgroundColor3=CREAM_SOFT,
                    ZIndex=4,
                ),
            },
            AnchorPoint=[0.5, 0],
            BackgroundColor3=PEACH,
            Visible=False,
        ),
        "Status": T(
            "TextLabel",
            U(0.2, 0, 0, 56),
            U(0.6, 0, 0, 32),
            "",
            21,
            TextColor3=WHITE,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0,
        ),
        "Toast": T(
            "TextLabel",
            U(0.15, 0, 0.16, 0),
            U(0.7, 0, 0, 74),
            "",
            30,
            TextColor3=GOLD_LT,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0,
        ),
        "Version": T(
            "TextLabel",
            U(1, -110, 1, -26),
            U(0, 96, 0, 20),
            "v3 · candy UI",
            12,
            TextXAlignment="Right",
            TextColor3=CREAM,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0.35,
        ),
        "ShopPanel": E("Frame", U(0.5, 0, 0.5, 0), U(0.86, 0, 0.78, 0), shop, **mid),
        "IndexPanel": E("Frame", U(0.5, 0, 0.5, 0), U(0.88, 0, 0.82, 0), index, **mid),
    }
