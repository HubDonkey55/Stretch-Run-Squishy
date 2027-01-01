# Stretch Run Squishy — 캔디·베이커리 테마 UI v7.6 (StarterGui > MallangiUI)
# 밝은 카툰 로블록스 결: 큰 둥근 버튼, 젤리 광택, 테마 구역 탭, 도감/사전 카드. 이름(Name)은 유지.
# - 외부 이미지 업로드(rbxassetid) 없이도 F5 즉시 100% 선명하게 보이는 순수 로블록스 벡터 캔디 UI
# - 친구 스크립트(src/client/Hud.client.luau)가 이름으로 찾는 모든 경로/Name 100% 유지
# - 수정 후: python3 build_world.py && 마지막에 나오는 rojo 명령 실행

from version import VERSION


def U(sx, ox, sy, oy):
    return {"UDim2": [[sx, ox], [sy, oy]]}


def UD(s, o):
    return {"UDim": [s, o]}


def rgb(hex_str):
    h = hex_str.lstrip("#")
    return [round(int(h[i : i + 2], 16) / 255.0, 4) for i in (0, 2, 4)]


# 파스텔·크림 팔레트 (색감 완화: 채도 약 45% 감소, 위험 빨강만 구분 유지)
CREAM = rgb("#FFF6E0")
CREAM_SOFT = rgb("#FFFDF5")
CREAM_DARK = rgb("#F0DFC4")
PLUM = rgb("#35172D")
PLUM_MID = rgb("#532A48")
PLUM_CARD = rgb("#351B30")
PLUM_DEEP = rgb("#210D1C")
GREEN = rgb("#60A07F")
GREEN_LT = rgb("#AEDEC3")
GREEN_DK = rgb("#335D48")
RED = rgb("#D96A5E")
RED_LT = rgb("#E8A198")
RED_DK = rgb("#7C3A35")
SKY = rgb("#8AB9DA")
SKY_LT = rgb("#C3E1EE")
SKY_DK = rgb("#3F6583")
GOLD = rgb("#D8B878")
GOLD_LT = rgb("#E3D69E")
GOLD_DK = rgb("#9F773B")
PINK = rgb("#E4A1B6")
PINK_LT = rgb("#F1CEDA")
LIME = rgb("#A5E5AE")
COIN_YEL = rgb("#E1D698")
WHITE = [1, 1, 1]
PEACH = rgb("#EAD3B7")
MUTED_BG = rgb("#F1EDF3")
MUTED_TXT = rgb("#7A617A")

FONT_BOLD = {
    "Font": {
        "family": "rbxassetid://12187361718",  # 나눔고딕. src/shared/Fonts.luau와 같은 글꼴
        "weight": "ExtraBold",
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


def gloss_bar(pos=U(0.06, 0, 0, 4), size=U(0.88, 0, 0.28, 0), trans=0.66, z=2):
    return E(
        "Frame",
        pos,
        size,
        {"Corner": corner(999)},
        BackgroundColor3=WHITE,
        BackgroundTransparency=trans,
        ZIndex=z,
        Active=False,
    )


def candy_button(
    pos,
    size,
    caption,
    top_c,
    bot_c,
    shadow_c=PLUM,
    ts=20,
    extra=None,
    text_color=WHITE,
    rad=18,
    z=3,
    text_stroke=True,
):
    kids = {
        "Corner": corner(rad),
        "Outline": stroke(PLUM, 3.5),
        "Shade": grad(top_c, bot_c, 90),
        "Gloss": gloss_bar(U(0.06, 0, 0, 4), U(0.88, 0, 0.28, 0), 0.62, z + 1),
        "Bevel": E(
            "Frame",
            U(0, 0, 1, -6),
            U(1, 0, 0, 6),
            {"Corner": corner(rad)},
            BackgroundColor3=shadow_c,
            BackgroundTransparency=0.35,
            ZIndex=z,
            Active=False,
        ),
    }
    if extra:
        kids.update(extra)
    btn_props = {
        "BackgroundColor3": bot_c,
        "TextColor3": text_color,
        "ZIndex": z,
    }
    if text_stroke:
        btn_props["TextStrokeColor3"] = PLUM
        btn_props["TextStrokeTransparency"] = 0
    return T("TextButton", pos, size, caption, ts, kids, **btn_props)


# --- 순수 로블록스 벡터 아이콘 부품 (업로드 없이 100% 선명!) ---
def icon_coin(pos, sz=38, z=5):
    return E(
        "Frame",
        pos,
        U(0, sz, 0, sz),
        {
            "Corner": corner(999),
            "Outline": stroke(PLUM, 3),
            "Shade": grad(GOLD_LT, GOLD, 90),
            "Inner": E(
                "Frame",
                U(0.16, 0, 0.16, 0),
                U(0.68, 0, 0.68, 0),
                {"Corner": corner(999), "Outline": stroke(GOLD_DK, 1.5)},
                BackgroundColor3=GOLD_LT,
                ZIndex=z + 1,
                Active=False,
            ),
            "Shine": E(
                "Frame",
                U(0.32, 0, 0.24, 0),
                U(0.16, 0, 0.52, 0),
                {"Corner": corner(999)},
                BackgroundColor3=WHITE,
                BackgroundTransparency=0.45,
                ZIndex=z + 2,
                Active=False,
            ),
        },
        BackgroundColor3=GOLD,
        ZIndex=z,
        Active=False,
    )


def icon_speed(pos, sz=34, z=5):
    return E(
        "Frame",
        pos,
        U(0, sz, 0, sz),
        {
            "Corner": corner(999),
            "Outline": stroke(PLUM, 2.5),
            "Shade": grad(GREEN_LT, GREEN, 90),
            "Bar1": E(
                "Frame",
                U(0.24, 0, 0.26, 0),
                U(0.56, 0, 0.16, 0),
                {"Corner": corner(999)},
                BackgroundColor3=WHITE,
                ZIndex=z + 1,
                Active=False,
            ),
            "Bar2": E(
                "Frame",
                U(0.16, 0, 0.48, 0),
                U(0.68, 0, 0.16, 0),
                {"Corner": corner(999)},
                BackgroundColor3=GOLD_LT,
                ZIndex=z + 1,
                Active=False,
            ),
            "Bar3": E(
                "Frame",
                U(0.28, 0, 0.70, 0),
                U(0.46, 0, 0.14, 0),
                {"Corner": corner(999)},
                BackgroundColor3=WHITE,
                ZIndex=z + 1,
                Active=False,
            ),
        },
        BackgroundColor3=GREEN,
        ZIndex=z,
        Active=False,
    )


def icon_income(pos, sz=34, z=5):
    return E(
        "Frame",
        pos,
        U(0, sz, 0, sz),
        {
            "Corner": corner(999),
            "Outline": stroke(PLUM, 2.5),
            "Shade": grad(SKY_LT, SKY, 90),
            "P1": E(
                "Frame",
                U(0.20, 0, 0.56, 0),
                U(0.16, 0, 0.24, 0),
                {"Corner": corner(3)},
                BackgroundColor3=WHITE,
                ZIndex=z + 1,
                Active=False,
            ),
            "P2": E(
                "Frame",
                U(0.42, 0, 0.40, 0),
                U(0.16, 0, 0.40, 0),
                {"Corner": corner(3)},
                BackgroundColor3=GOLD_LT,
                ZIndex=z + 1,
                Active=False,
            ),
            "P3": E(
                "Frame",
                U(0.64, 0, 0.22, 0),
                U(0.16, 0, 0.58, 0),
                {"Corner": corner(3)},
                BackgroundColor3=LIME,
                ZIndex=z + 1,
                Active=False,
            ),
        },
        BackgroundColor3=SKY,
        ZIndex=z,
        Active=False,
    )


def icon_shop_badge(pos, sz=46, z=5):
    return E(
        "Frame",
        pos,
        U(0, sz, 0, sz),
        {
            "Corner": corner(999),
            "Outline": stroke(PLUM, 3),
            "Shade": grad(CREAM_SOFT, CREAM_DARK, 90),
            "Roof": E(
                "Frame",
                U(0.16, 0, 0.20, 0),
                U(0.68, 0, 0.26, 0),
                {
                    "Corner": corner(6),
                    "Outline": stroke(PLUM, 2),
                    "Stripe": E(
                        "Frame",
                        U(0.34, 0, 0, 0),
                        U(0.32, 0, 1, 0),
                        BackgroundColor3=CREAM_SOFT,
                        ZIndex=z + 3,
                        Active=False,
                    ),
                },
                BackgroundColor3=PINK,
                ZIndex=z + 2,
                Active=False,
            ),
            "Base": E(
                "Frame",
                U(0.22, 0, 0.44, 0),
                U(0.56, 0, 0.34, 0),
                {
                    "Corner": corner(5),
                    "Outline": stroke(PLUM, 2),
                    "Door": E(
                        "Frame",
                        U(0.34, 0, 0.32, 0),
                        U(0.32, 0, 0.68, 0),
                        {"Corner": corner(4)},
                        BackgroundColor3=GOLD,
                        ZIndex=z + 2,
                        Active=False,
                    ),
                },
                BackgroundColor3=CREAM_SOFT,
                ZIndex=z + 1,
                Active=False,
            ),
        },
        BackgroundColor3=CREAM,
        ZIndex=z,
        Active=False,
    )


def icon_squishy_badge(pos, sz=46, z=5):
    return E(
        "Frame",
        pos,
        U(0, sz, 0, sz),
        {
            "Corner": corner(999),
            "Outline": stroke(PLUM, 3),
            "Shade": grad(CREAM_SOFT, CREAM_DARK, 90),
            "Blob": E(
                "Frame",
                U(0.18, 0, 0.28, 0),
                U(0.64, 0, 0.50, 0),
                {
                    "Corner": corner(999),
                    "Outline": stroke(PLUM, 2),
                    "Shade": grad(PINK_LT, PINK, 90),
                    "EyeL": E(
                        "Frame",
                        U(0.26, 0, 0.34, 0),
                        U(0, 5, 0, 5),
                        {"Corner": corner(999)},
                        BackgroundColor3=PLUM,
                        ZIndex=z + 2,
                        Active=False,
                    ),
                    "EyeR": E(
                        "Frame",
                        U(0.60, 0, 0.34, 0),
                        U(0, 5, 0, 5),
                        {"Corner": corner(999)},
                        BackgroundColor3=PLUM,
                        ZIndex=z + 2,
                        Active=False,
                    ),
                    "CheekL": E(
                        "Frame",
                        U(0.16, 0, 0.56, 0),
                        U(0, 5, 0, 3),
                        {"Corner": corner(999)},
                        BackgroundColor3=RED_LT,
                        ZIndex=z + 2,
                        Active=False,
                    ),
                    "CheekR": E(
                        "Frame",
                        U(0.68, 0, 0.56, 0),
                        U(0, 5, 0, 3),
                        {"Corner": corner(999)},
                        BackgroundColor3=RED_LT,
                        ZIndex=z + 2,
                        Active=False,
                    ),
                },
                BackgroundColor3=PINK,
                ZIndex=z + 1,
                Active=False,
            ),
        },
        BackgroundColor3=CREAM,
        ZIndex=z,
        Active=False,
    )


# --- HUD 부품: 알약형 재화 칸, 큰 메뉴 버튼 ---
# 주의: UIGradient는 BackgroundColor3와 곱해집니다. 그라데이션 색을 그대로 보이려면 바탕을 WHITE로 둡니다.
def text_stroke(color=PLUM, thickness=2.5):  # 글자를 따라가는 두꺼운 외곽선
    return stroke(color, thickness, "Contextual")


def text_limit(biggest):  # TextScaled 글씨가 너무 커지지 않게
    return {"$className": "UITextSizeConstraint", "$properties": {"MaxTextSize": biggest, "MinTextSize": 9}}


def phone(d, pos=None, size=None, scale=None, hidden=False):
    """휴대폰에서 쓸 자리와 크기를 속성으로 적어 둡니다. Hud.client.luau가 읽어서 적용합니다."""
    a = d.setdefault("$attributes", {})
    if pos:
        a["PhonePosition"] = pos
    if size:
        a["PhoneSize"] = size
    if scale:
        a["PhoneScale"] = {"Float64": scale}
    if hidden:
        a["PhoneHidden"] = {"Bool": True}
    return d


def bright(d):  # 그라데이션이 있는 조각의 바탕을 흰색으로 바꿔 파스텔 색이 그대로 보이게 합니다(HUD 아이콘용)
    if "Shade" in d:
        d["$properties"]["BackgroundColor3"] = WHITE
    for k, v in d.items():
        if isinstance(v, dict) and not k.startswith("$"):
            bright(v)
    return d


def grad_many(colors, rot=0):  # 여러 색이 이어지는 그라데이션
    n = len(colors) - 1
    return {
        "$className": "UIGradient",
        "$properties": {
            "Color": {"ColorSequence": {"keypoints": [{"time": round(k / n, 4), "color": rgb(c)} for k, c in enumerate(colors)]}},
            "Rotation": rot,
        },
    }


CANDY_RAINBOW = ["#FF9274", "#FFCE66", "#F7EC84", "#85E1AC", "#78D4F9", "#AE99F4", "#F89CD1"]  # 형광이 아닌 파스텔 무지개
HUD_YELLOW = rgb("#FFDC49")
HUD_INK = rgb("#221C32")
FONT_FUN = {"Font": {"family": "rbxasset://fonts/families/FredokaOne.json", "weight": "Regular", "style": "Normal"}}  # 통통한 숫자와 영어. 한글은 로블록스 기본 글꼴로 나옵니다
# PC에서는 가운데를 기준으로 좌우 버튼을 맞추고, 작은 화면에서는 최소 폭을 확보합니다.
HUD_BTN, HUD_GAP, HUD_BOTTOM = 60, 9, 12
STATS_H = 50
STATS_Y = HUD_BOTTOM + HUD_BTN + HUD_GAP
STRETCH_Y = STATS_Y + STATS_H + 14 + 28
# 휴대폰 배치: 왼손(이동)과 오른손(점프, 늘려, 놓기) 자리를 비웁니다.
#   왼쪽 위 코인과 얇은 속도 막대 / 오른쪽 위 상점, 도감, 오늘의 목표 / 아래 가운데 늘어남 막대(들고 있을 때만)
PHONE_W = 408  # 줄이기 전의 폭. 안의 글씨와 그림 자리가 이 폭에 맞춰져 있습니다
PHONE_STATS, PHONE_COIN, PHONE_BTN, PHONE_BAR = 0.5, 1.4, 0.7, 0.62  # 줄이는 비율(코인은 속도 막대 안에 있어 다시 키움)


def hud_bounds(button=False):
    low, high = (200, 476) if button else (408, 960)
    return {"$className": "UISizeConstraint", "$properties": {"MinSize": [low, 0], "MaxSize": [high, 200]}}


def art(name, pos, size, z, replaces="", rad=0, trans=0.0):
    """HudArt.client.luau가 src/hudart/<name>의 그림을 넣는 자리. 그림을 못 그리는 기기에서는 숨은 채로 있고 replaces의 조각이 그대로 보입니다."""
    d = E("ImageLabel", pos, size, {"Corner": corner(rad)} if rad else None, BackgroundTransparency=1, ImageTransparency=trans, Visible=False, ZIndex=z, Active=False)
    d["$attributes"] = {"Art": {"String": name}, "Replaces": {"String": replaces}}
    return d


def rim(rad, z=5):  # 안쪽의 옅은 흰 테두리
    s = stroke(WHITE, 2)
    s["$properties"]["Transparency"] = 0.45
    return E("Frame", U(0, 2, 0, 2), U(1, -4, 1, -4), {"Corner": corner(rad - 2), "Line": s}, BackgroundTransparency=1, ZIndex=z, Active=False)


def menu_button(index):
    # 아이콘과 글자를 한 쌍으로 가운데 정렬합니다. 두 메뉴 모두 즉시 구매하는 기능은 없습니다.
    title, sprite, word = ("도감", "squishy", "word_index") if index else ("상점", "shop", "word_shop")
    icon = icon_squishy_badge if index else icon_shop_badge
    shade = grad_many(["#F6DA78", "#A7E68B", "#7BDEED", "#BBA2F5", "#FB93CD"], 8) if index else grad_many(["#FFF18D", "#FFCA38", "#FF9B24"], 90)
    kids = {
        "Bounds": hud_bounds(True),
        "Corner": corner(12),
        "Outline": stroke(HUD_INK, 2.5),
        "Shade": shade,
        "Facets": art("facets", U(0, 0, 0, 0), U(1, 0, 1, 0), 4, rad=12, trans=0.52),
        "Rim": rim(12),
        "Lip": E("Frame", U(0, 5, 1, -6), U(1, -10, 0, 5), {"Corner": corner(5)}, BackgroundColor3=HUD_INK, BackgroundTransparency=0.84, ZIndex=4, Active=False),
        "Gloss": gloss_bar(U(0, 6, 0, 3), U(1, -12, 0, 14), 0.79, 4),
        "Icon": bright(icon(U(0.5, -66, 0.5, -22), 44, 5)),
        "Label": T("TextLabel", U(0.5, -19, 0, 0), U(0, 88, 1, -2), title, 30, {"Edge": text_stroke(HUD_INK, 3)}, TextColor3=WHITE, ZIndex=6),
        "IconArt": art(sprite, U(0.5, -74, 0.5, -29), U(0, 58, 0, 58), 7, "Icon"),
        "WordArt": art(word, U(0.5, -13, 0.5, -23), U(0, 78, 0, 46), 7, "Label"),
        "Sub": T("TextLabel", U(0, 0, 0, 0), U(0, 0, 0, 0), "", Visible=False),
        "SubArt": E("ImageLabel", U(0, 0, 0, 0), U(0, 0, 0, 0), Visible=False, BackgroundTransparency=1),
    }
    if index:
        kids["Badge"] = T(
            "TextLabel", U(1, -31, 0, -7), U(0, 36, 0, 36), "1", 21,
            {"Corner": corner(999), "Outline": stroke(HUD_INK, 2.5), "Edge": text_stroke(HUD_INK, 1.5)},
            BackgroundTransparency=0, BackgroundColor3=rgb("#F53E51"), TextColor3=WHITE,
            FontFace=FONT_FUN, Visible=False, ZIndex=9,
        )
        phone(kids["Badge"], U(1, -17, 0, -5), U(0, 28, 0, 28))  # 휴대폰은 버튼이 좁아 "도감" 글씨를 가리지 않게
    offset = 4 if index else -4
    b = T("TextButton", U(0.5, offset, 1, -HUD_BOTTOM), U(0.25, -4, 0, HUD_BTN), "", 22, kids,
          AnchorPoint=[0 if index else 1, 1], BackgroundColor3=WHITE, AutoButtonColor=False, ZIndex=3)
    return phone(b, U(1, -117 if index else -123, 0, 46), U(0, 156, 0, HUD_BTN), scale=PHONE_BTN)


def awning_stripes(count=8, z=6):
    d = {}
    w = 1.0 / count
    for i in range(count):
        col = PINK if i % 2 == 0 else CREAM_SOFT
        d[f"St{i+1}"] = E(
            "Frame",
            U(round(i * w, 4), 0, 0, 0),
            U(round(w, 4), 1, 1, 0),
            {"Corner": corner(8)},
            BackgroundColor3=col,
            ZIndex=z,
            Active=False,
        )
    return d


def row(order, name, detail, buttons, icon_widget=None):
    kids = {
        "Corner": corner(18),
        "Outline": stroke(PLUM, 3),
        "Shade": grad(
            rgb("#EFFAF4") if buttons else MUTED_BG,
            rgb("#E3F1E9") if buttons else rgb("#E5DFE8"),
            90,
        ),
        "Title": T(
            "TextLabel",
            U(0, 72 if icon_widget else 16, 0, 12),
            U(0.46, 0, 0, 28),
            name,
            20,
            TextXAlignment="Left",
            TextColor3=PLUM if buttons else MUTED_TXT,
            ZIndex=7,
        ),
        "Detail": T(
            "TextLabel",
            U(0, 72 if icon_widget else 16, 0, 44),
            U(0.46, 0, 0, 34),
            detail,
            14,
            TextXAlignment="Left",
            TextColor3=rgb("#462E3E") if buttons else MUTED_TXT,
            TextWrapped=True,
            ZIndex=7,
        ),
    }
    if icon_widget:
        kids["Icon"] = icon_widget
    if buttons:
        kids["BuyOne"] = candy_button(
            U(1, -186, 0.5, -28),
            U(0, 84, 0, 56),
            "+1",
            GREEN_LT,
            GREEN,
            GREEN_DK,
            16,
            rad=14,
            z=7,
        )
        kids["BuyMax"] = candy_button(
            U(1, -94, 0.5, -28),
            U(0, 84, 0, 56),
            "최대",
            GOLD_LT,
            GOLD,
            GOLD_DK,
            16,
            rad=14,
            z=7,
        )
    return E(
        "Frame",
        U(0, 0, 0, 0),
        U(1, -8, 0, 90),
        kids,
        BackgroundColor3=rgb("#EAF5EF") if buttons else MUTED_BG,
        LayoutOrder=order,
        ZIndex=6,
    )


def ui():
    # --- 상점 모달 (ShopPanel) ---
    speed = row(1, "속도 올리기", "달리기 속도가 빨라져요", True, icon_speed(U(0, 14, 0.5, -22), 44, 7))
    slot2 = row(
        2,
        "일일 보상",
        "매일 접속하면 코인과 말랑이를 줘요",
        True,
        E(
            "Frame",
            U(0, 14, 0.5, -22),
            U(0, 44, 0, 44),
            {"Corner": corner(14), "Outline": stroke(PLUM, 2)},
            BackgroundColor3=CREAM_DARK,
            ZIndex=7,
        ),
    )
    slot3 = row(
        3,
        "환생",
        "처음부터 다시 시작하고 영구 보너스를 받아요",
        True,
        E(
            "Frame",
            U(0, 14, 0.5, -22),
            U(0, 44, 0, 44),
            {"Corner": corner(14), "Outline": stroke(PLUM, 2)},
            BackgroundColor3=PEACH,
            ZIndex=7,
        ),
    )
    del slot2["BuyMax"]  # 일일 보상도 버튼 하나. src/client/Daily.client.luau
    slot2["BuyOne"]["$properties"]["Size"] = U(0, 176, 0, 56)
    del slot3["BuyMax"]  # 환생은 버튼 하나. 글과 동작은 src/client/Rebirth.client.luau
    slot3["BuyOne"]["$properties"]["Size"] = U(0, 176, 0, 56)
    shop = {
        "SizeLimit": limit(620, 460),
        "Corner": corner(28),
        "Outline": stroke(PLUM, 5),
        "Awning": E(
            "Frame",
            U(0, 14, 0, 8),
            U(1, -28, 0, 24),
            {"Corner": corner(10), **awning_stripes(8, 6)},
            BackgroundColor3=PINK,
            ZIndex=5,
        ),
        "HeaderBand": E(
            "Frame",
            U(0, 10, 0, 28),
            U(1, -20, 0, 52),
            {
                "Corner": corner(16),
                "Outline": stroke(PLUM, 3),
                "Shade": grad(GOLD_LT, GOLD, 90),
            },
            BackgroundColor3=GOLD,
            ZIndex=6,
        ),
        "Title": T(
            "TextLabel",
            U(0, 26, 0, 30),
            U(0.38, 0, 0, 48),
            "상점",
            26,
            TextXAlignment="Left",
            TextColor3=PLUM,
            ZIndex=8,
        ),
        "Coins": T(
            "TextLabel",
            U(0.36, 0, 0, 30),
            U(0.64, -90, 0, 48),
            "0 코인",
            22,
            TextXAlignment="Right",
            TextColor3=WHITE,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0,
            ZIndex=8,
        ),
        "Close": candy_button(
            U(1, -60, 0, 31),
            U(0, 44, 0, 44),
            "X",
            RED_LT,
            RED,
            RED_DK,
            22,
            rad=14,
            z=8,
        ),
        "Tray": E(
            "Frame",
            U(0, 12, 0, 90),
            U(1, -24, 1, -102),
            {"Corner": corner(20), "Outline": stroke(CREAM_DARK, 2)},
            BackgroundColor3=CREAM_SOFT,
            ZIndex=5,
        ),
        "List": E(
            "ScrollingFrame",
            U(0, 20, 0, 98),
            U(1, -40, 1, -118),
            {
                "Layout": {
                    "$className": "UIListLayout",
                    "$properties": {"SortOrder": "LayoutOrder", "Padding": UD(0, 10)},
                },
                "Speed": speed,
                "Slot2": slot2,
                "Slot3": slot3,
            },
            BackgroundTransparency=1,
            ScrollBarThickness=6,
            ScrollBarImageColor3=PLUM,
            CanvasSize=U(0, 0, 0, 0),
            AutomaticCanvasSize="Y",
            ZIndex=6,
        ),
    }

    # --- 말랑이 도감 모달 (IndexPanel · 4x3 PC 최적화) ---
    cell = E(
        "Frame",
        U(0, 0, 0, 0),
        U(0, 180, 0, 238),
        {
            "Corner": corner(18),
            "Outline": stroke(PLUM, 3),
            "Shade": grad(WHITE, CREAM, 90),
            "Picture": E(
                "ViewportFrame",
                U(0.5, 0, 0, 10),
                U(0, 92, 0, 62),
                {
                    "Corner": corner(14),
                    "Outline": stroke(PLUM, 2.5),
                    "Mark": T(
                        "TextLabel",
                        U(0, 0, 0, 0),
                        U(1, 0, 1, 0),
                        "?",
                        30,
                        TextColor3=WHITE,
                        TextStrokeColor3=PLUM,
                        TextStrokeTransparency=0,
                        ZIndex=8,
                    ),
                },
                AnchorPoint=[0.5, 0],
                BackgroundColor3=rgb("#E8DCE8"),
                ZIndex=7,
            ),
            "Title": T(
                "TextLabel",
                U(0, 4, 0, 72),
                U(1, -8, 0, 24),
                "이름",
                17,
                TextColor3=PLUM,
                TextScaled=False,
                ZIndex=7,
            ),
            "Rarity": T(
                "TextLabel",
                U(0.5, 0, 0, 99),
                U(0, 88, 0, 26),
                "등급",
                17,
                {"Corner": corner(999), "Outline": stroke(PLUM, 1.5)},
                AnchorPoint=[0.5, 0],
                BackgroundTransparency=0,
                BackgroundColor3=CREAM_DARK,
                TextColor3=PLUM,
                ZIndex=7,
            ),
            "Detail": T(
                "TextLabel",
                U(0, 6, 0, 128),
                U(1, -12, 0, 104),
                "설명",
                16,
                TextColor3=rgb("#6B4A5E"),
                TextWrapped=True,
                ZIndex=7,
            ),
        },
        BackgroundColor3=CREAM_SOFT,
        Visible=False,
        ZIndex=6,
    )
    index = {
        "SizeLimit": limit(860, 640),
        "Corner": corner(28),
        "Outline": stroke(PLUM, 5),
        "Awning": E(
            "Frame",
            U(0, 14, 0, 8),
            U(1, -28, 0, 24),
            {"Corner": corner(10), **awning_stripes(10, 6)},
            BackgroundColor3=SKY,
            ZIndex=5,
        ),
        "HeaderBand": E(
            "Frame",
            U(0, 10, 0, 28),
            U(1, -20, 0, 52),
            {
                "Corner": corner(16),
                "Outline": stroke(PLUM, 3),
                "Shade": grad(SKY_LT, SKY, 90),
            },
            BackgroundColor3=SKY,
            ZIndex=6,
        ),
        "Title": T(
            "TextLabel",
            U(0, 26, 0, 30),
            U(1, -100, 0, 48),
            "말랑이 도감",
            26,
            TextXAlignment="Left",
            TextColor3=WHITE,
            TextStrokeColor3=PLUM,
            TextStrokeTransparency=0,
            ZIndex=8,
        ),
        "Close": candy_button(
            U(1, -60, 0, 31),
            U(0, 44, 0, 44),
            "X",
            RED_LT,
            RED,
            RED_DK,
            22,
            rad=14,
            z=8,
        ),
        "Tray": E(
            "Frame",
            U(0, 12, 0, 140),
            U(1, -24, 1, -152),
            {"Corner": corner(20), "Outline": stroke(CREAM_DARK, 2)},
            BackgroundColor3=CREAM_SOFT,
            ZIndex=5,
        ),
        "List": E(
            "ScrollingFrame",
            U(0, 20, 0, 148),
            U(1, -40, 1, -168),
            {
                "Layout": {
                    "$className": "UIGridLayout",
                    "$properties": {
                        "SortOrder": "LayoutOrder",
                        "CellSize": U(0.25, -10, 0, 238),
                        "CellPadding": U(0, 10, 0, 10),
                    },
                }
            },
            BackgroundTransparency=1,
            ScrollBarThickness=6,
            ScrollBarImageColor3=PLUM,
            CanvasSize=U(0, 0, 0, 0),
            AutomaticCanvasSize="Y",
            ZIndex=6,
        ),
        "Template": cell,
        # 구역별로 골라 보는 버튼
        "Tabs": E(
            "Frame",
            U(0, 14, 0, 90),
            U(1, -28, 0, 44),
            {
                n: candy_button(U(k * 0.2, 2, 0, 0), U(0.2, -8, 1, 0), cap, SKY_LT, SKY, SKY_DK, 18, rad=12, z=8)
                for k, (n, cap) in enumerate((("All", "전체"), ("Zone1", "베이커리"), ("Zone2", "과일 정원"), ("Zone3", "동물 협곡"), ("Zone4", "별빛 동굴")))
            },
            BackgroundTransparency=1,
            ZIndex=7,
        ),
    }

    # --- 상시 노출 PC HUD (기본 채팅창이 있는 좌측 상단을 완전히 피해서 배치!) ---
    hud = {
        # 우측 상단 게임 타이틀 & 조작키 배지
        "GameBadge": E(
            "Frame",
            U(1, -20, 0, 14),
            U(0, 232, 0, 50),
            {
                "Corner": corner(999),
                "Outline": stroke(PLUM, 4),
                "Shade": grad(CREAM_SOFT, PEACH, 90),
                "Gloss": gloss_bar(U(0.08, 0, 0, 4), U(0.84, 0, 0.28, 0), 0.55, 4),
                "LogoA": E(
                    "Frame",
                    U(0, 14, 0.5, -11),
                    U(0, 22, 0, 22),
                    {"Corner": corner(999), "Outline": stroke(PLUM, 2)},
                    BackgroundColor3=PINK,
                    ZIndex=4,
                    Active=False,
                ),
                "LogoB": E(
                    "Frame",
                    U(0, 28, 0.5, -13),
                    U(0, 22, 0, 22),
                    {"Corner": corner(999), "Outline": stroke(PLUM, 2)},
                    BackgroundColor3=GREEN_LT,
                    ZIndex=5,
                    Active=False,
                ),
                "LogoC": E(
                    "Frame",
                    U(0, 42, 0.5, -10),
                    U(0, 20, 0, 20),
                    {"Corner": corner(999), "Outline": stroke(PLUM, 2)},
                    BackgroundColor3=GOLD_LT,
                    ZIndex=4,
                    Active=False,
                ),
                "Name": T(
                    "TextLabel",
                    U(0, 68, 0, 0),
                    U(1, -78, 1, 0),
                    "말랑이 베이커리",
                    22,
                    TextXAlignment="Left",
                    TextColor3=PLUM,
                    ZIndex=6,
                ),
            },
            AnchorPoint=[1, 0],
            BackgroundColor3=CREAM,
            ZIndex=3,
        ),
        "KeyHints": E(
            "Frame",
            U(1, -20, 0, 70),
            U(0, 232, 0, 28),
            {
                "Corner": corner(999),
                "Outline": stroke(PLUM, 2.5),
                "Text": T(
                    "TextLabel",
                    U(0, 8, 0, 0),
                    U(1, -16, 1, 0),
                    "E 잡기 · F 늘리기 · G 놓기",
                    13,
                    TextColor3=CREAM,
                    ZIndex=4,
                ),
            },
            AnchorPoint=[1, 0],
            BackgroundColor3=PLUM_CARD,
            BackgroundTransparency=0.14,
            ZIndex=3,
        ),
        # 하단 중앙 메뉴 버튼 (상점 / 도감) — 아래에서 AnchorPoint 포함해 대입
        "ShopButton": None,
        "IndexButton": None,
        "Stats": None,
    }
    hud["ShopButton"] = menu_button(False)
    hud["IndexButton"] = menu_button(True)

    def hud_text(pos, size, text, ts, color, side, z=7, edge=3):
        return T("TextLabel", pos, size, text, ts, {"Edge": text_stroke(HUD_INK, edge), "Fit": text_limit(ts), "Puff": grad(WHITE, rgb("#E2D2DE"))}, TextScaled=True, TextXAlignment=side, TextColor3=color, RichText=True, FontFace=FONT_FUN, ZIndex=z)

    hud["Stats"] = phone(
        E(
            "Frame",
            U(0.5, 0, 1, -STATS_Y),
            U(0.5, 0, 0, STATS_H),
            {
                "Bounds": hud_bounds(),
                # 기존 숫자와 아이콘 경로는 유지합니다. 버튼과 함께 화면 왼쪽 아래에 배치합니다.
                "CoinButton": T(
                    "TextButton", U(0, 0, 0, 0), U(0, 192, 0, 64), "", 16,
                    {
                        "Corner": corner(18),
                        "Outline": stroke(rgb("#493644"), 2),
                        "Arrow": T("TextLabel", U(1, -26, 0, 0), U(0, 22, 1, 0), "›", 28,
                                   TextColor3=rgb("#A96731"), Active=False, ZIndex=5),
                    },
                    BackgroundColor3=rgb("#FFF1D0"), AutoButtonColor=True, ZIndex=4,
                ),
                "CoinIcon": bright(icon_coin(U(0, 9, 0, 12), 40, 5)),
                "CoinArt": art("coin", U(0, 4, 0, 7), U(0, 50, 0, 50), 6, "CoinIcon"),
                "Coins": T("TextLabel", U(0, 55, 0, 4), U(0, 112, 0, 32), "0", 25,
                           {"Fit": text_limit(25), "Edge": text_stroke(rgb("#402B39"), 0.6)}, TextScaled=True, TextXAlignment="Left",
                           TextColor3=rgb("#402B39"), RichText=True, FontFace=FONT_FUN, Active=False, ZIndex=7),
                "PerSecond": T("TextLabel", U(0, 56, 0, 35), U(0, 110, 0, 24), "+0", 18,
                               {"Fit": text_limit(18), "Edge": text_stroke(rgb("#366856"), 0.4)}, TextScaled=True, TextXAlignment="Left",
                               TextColor3=rgb("#366856"), RichText=True, FontFace=FONT_FUN, Active=False, ZIndex=7),
                # 속도 강화 막대. LevelFill의 폭과 LevelText는 Hud.client.luau가 단계에 맞춰 바꿉니다
                "LevelBar": E(
                    "Frame",
                    U(0, 0, 0, 0),
                    U(1, 0, 0, 50),
                    {
                        "Corner": corner(11),
                        "Outline": stroke(WHITE, 3),
                        "Shade": grad_many(["#438FFC", "#245FED", "#2443C7"], 90),
                        "Facets": art("facets", U(0, 0, 0, 0), U(1, 0, 1, 0), 3, rad=11, trans=0.55),
                        "Rim": rim(11),
                    },
                    BackgroundColor3=WHITE,
                    ZIndex=3,
                    Active=False,
                ),
                "LevelFill": E(
                    "Frame",
                    U(0, 0, 0, 0),
                    U(0, 54, 0, 50),
                    {
                        "Corner": corner(11),
                        "Shade": grad_many(CANDY_RAINBOW),
                        "Rim": rim(11, 4),
                        "FaceArt": art("squishy", U(1, -53, 0.5, -26), U(0, 52, 0, 52), 6, "Face"),
                        # 채워진 끝에 앉은 말랑이
                        "Face": E(
                            "Frame",
                            U(1, -44, 0.5, -19),
                            U(0, 40, 0, 38),
                            {
                                "Corner": corner(999),
                                "Outline": stroke(PLUM, 3),
                                "EyeL": E("Frame", U(0.24, 0, 0.34, 0), U(0, 6, 0, 8), {"Corner": corner(999)}, BackgroundColor3=PLUM, ZIndex=6),
                                "EyeR": E("Frame", U(0.60, 0, 0.34, 0), U(0, 6, 0, 8), {"Corner": corner(999)}, BackgroundColor3=PLUM, ZIndex=6),
                                "CheekL": E("Frame", U(0.10, 0, 0.60, 0), U(0, 8, 0, 5), {"Corner": corner(999)}, BackgroundColor3=RED_LT, ZIndex=6),
                                "CheekR": E("Frame", U(0.70, 0, 0.60, 0), U(0, 8, 0, 5), {"Corner": corner(999)}, BackgroundColor3=RED_LT, ZIndex=6),
                            },
                            BackgroundColor3=PINK_LT,
                            ZIndex=5,
                            Active=False,
                        ),
                    },
                    BackgroundColor3=WHITE,
                    ZIndex=4,
                    Active=False,
                ),
                "Speed": hud_text(U(0, 66, 0, 0), U(0, 200, 0, 50), "속도 22", 27, WHITE, "Left"),
                # 그림을 쓸 수 있으면 "속도"는 주아 글씨 그림으로, 숫자는 SpeedNumber로 보여줍니다(HudArt.client.luau)
                "SpeedArt": art("word_speed", U(0, 64, 0, 5), U(0, 61, 0, 40), 7, "Speed"),
                "SpeedNumber": hud_text(U(0, 132, 0, 0), U(0, 104, 0, 50), "", 29, WHITE, "Left"),
                "LevelText": hud_text(U(1, -168, 0, 3), U(0, 100, 0, 44), "2구역까지\n0/6", 27, WHITE, "Right"),
            },
            AnchorPoint=[0.5, 1],
            BackgroundTransparency=1,
            ZIndex=2,
            Active=False,
        ),
        U(0, 8 + round(PHONE_W * PHONE_STATS / 2), 0, 77), U(0, PHONE_W, 0, STATS_H), scale=PHONE_STATS,
    )
    for name in ("CoinButton", "CoinIcon", "CoinArt", "Coins", "PerSecond"):
        phone(hud["Stats"][name], scale=PHONE_COIN)
    for name in ("GameBadge", "KeyHints"):  # 휴대폰에서는 자리가 좁고 키보드 안내가 필요 없어 숨깁니다
        phone(hud[name], hidden=True)

    mid = {
        "AnchorPoint": [0.5, 0.5],
        "BackgroundColor3": CREAM,
        "Visible": False,
        "Active": True,
        "ZIndex": 9,
    }

    def seg(c, z, text, text_c):
        return E(
            "Frame",
            U(0, 0, 0, 0),
            U(0, 0, 1, 0),
            {
                "Corner": corner(8),
                "Label": T("TextLabel", U(0, 2, 0, 0), U(1, -4, 1, 0), text, 17, {"TextLimit": text_limit(17)}, TextColor3=text_c, TextScaled=True, ZIndex=z + 2),
            },
            BackgroundColor3=c,
            ZIndex=z,
        )

    return {
        "$className": "ScreenGui",
        "$properties": {
            "Enabled": True,
            "ResetOnSpawn": False,
            "IgnoreGuiInset": False,
            "DisplayOrder": 10,
            "ZIndexBehavior": "Sibling",
        },
        # 그림과 움직임을 맡는 스크립트. UI와 함께 다니므로 build_world.py에 따로 적지 않습니다
        "HudArt": {"$path": "src/client/HudArt.client.luau", "Images": {"$path": "src/hudart"}},
        "Hud": E("Frame", U(0, 0, 0, 0), U(1, 0, 1, 0), hud, BackgroundTransparency=1),
        # 늘어남 막대: 들고 있을 때만 HUD 블록 바로 위에 같은 폭으로 나옵니다(휴대폰은 화면 아래 가운데, 두 손 사이).
        # 초록(좋음)과 빨강(위험) 구간의 글씨는 구간 안에 있어 구간이 움직이면 함께 움직입니다
        "StretchBar": phone(E(
            "Frame",
            U(0.5, 0, 1, -STRETCH_Y),
            U(0.5, 0, 0, 28),
            {
                "Bounds": hud_bounds(),
                "Corner": corner(11),
                "Outline": stroke(HUD_INK, 2.5),
                "SlowLabel": T("TextLabel", U(0, 0, 0, 0), U(0.214, 0, 1, 0), "느림", 17, TextColor3=rgb("#194660"), ZIndex=4),
                "Good": seg(rgb("#78D79C"), 2, "빨라요!", rgb("#1F4A33")),
                "Danger": seg(rgb("#FA827D"), 3, "위험!", rgb("#5E1D18")),
                "Needle": E(
                    "Frame",
                    U(0, 0, 0.5, 0),
                    U(0, 9, 1, 10),
                    {"Corner": corner(999), "Outline": stroke(rgb("#171522"), 2.5)},
                    AnchorPoint=[0.5, 0.5],
                    BackgroundColor3=WHITE,
                    ZIndex=6,
                ),
            },
            AnchorPoint=[0.5, 0],
            BackgroundColor3=rgb("#8EDBFA"),
            Visible=False,
            ZIndex=5,
        ), U(0.5, 0, 1, -78), U(0, PHONE_W, 0, 32), scale=PHONE_BAR),
        # 막대 바로 위의 안내. 길면 글씨가 줄어듭니다.
        "Status": phone(T(
            "TextLabel",
            U(0.5, 0, 1, -STRETCH_Y - 44),
            U(0.9, 0, 0, 34),
            "",
            27,
            {"Edge": text_stroke(PLUM, 3.5), "TextLimit": text_limit(27)},
            TextColor3=HUD_YELLOW,
            AnchorPoint=[0.5, 0], TextScaled=True,
            ZIndex=6,
        ), U(0.5, 0, 1, -106), U(0, 306, 0, 24)),
        "Toast": phone(T(
            "TextLabel",
            U(0.2, 0, 0, 40),
            U(0.6, 0, 0, 74),
            "",
            32,
            {"Edge": text_stroke(PLUM, 3.5), "TextLimit": text_limit(32)},
            TextColor3=HUD_YELLOW,
            TextScaled=True,
            ZIndex=8,
        ), U(0.2, 0, 0, 84), U(0.6, 0, 0, 24)),
        "Version": phone(T(
            "TextLabel",
            U(1, -116, 1, -30),
            U(0, 102, 0, 22),
            f"{VERSION} · Bakery",
            12,
            {"Corner": corner(999), "Outline": stroke(PLUM, 2)},
            BackgroundTransparency=0.25,
            BackgroundColor3=PLUM_CARD,
            TextXAlignment="Center",
            TextColor3=CREAM,
            FontFace={"Font": {"family": "rbxasset://fonts/families/BuilderSans.json", "weight": "ExtraBold", "style": "Normal"}},  # 영어와 숫자만 있는 곳
            ZIndex=4,
        ), U(0.5, -51, 1, -26)),
        "Reward": E(
            "Frame",
            U(0.5, 0, 0.42, 0),
            U(0, 420, 0, 420),
            {
                "Ray": E(
                    "Frame",
                    U(0.5, 0, 0.4, 0),
                    U(0, 34, 0, 520),
                    {
                        "Fade": {
                            "$className": "UIGradient",
                            "$properties": {
                                "Rotation": 90,
                                "Transparency": {
                                    "NumberSequence": {
                                        "keypoints": [
                                            {"time": 0, "value": 1, "envelope": 0},
                                            {"time": 0.5, "value": 0.1, "envelope": 0},
                                            {"time": 1, "value": 1, "envelope": 0},
                                        ]
                                    }
                                },
                            },
                        }
                    },
                    AnchorPoint=[0.5, 0.5],
                    BackgroundColor3=WHITE,
                    Visible=False,
                    ZIndex=1,
                ),
                "Glow": E(
                    "Frame",
                    U(0.5, 0, 0.4, 0),
                    U(0, 260, 0, 260),
                    {"Round": corner(0, 1)},
                    AnchorPoint=[0.5, 0.5],
                    BackgroundColor3=WHITE,
                    BackgroundTransparency=0.5,
                    ZIndex=2,
                ),
                "Picture": E(
                    "ViewportFrame",
                    U(0.5, 0, 0.4, 0),
                    U(0, 200, 0, 200),
                    AnchorPoint=[0.5, 0.5],
                    BackgroundTransparency=1,
                    ZIndex=3,
                ),
                "Banner": T(
                    "TextLabel",
                    U(0, 0, 0.02, 0),
                    U(1, 0, 0, 44),
                    "수집 성공!",
                    36,
                    TextColor3=GOLD_LT,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=4,
                ),
                "Rarity": T(
                    "TextLabel",
                    U(0, 0, 0.66, 0),
                    U(1, 0, 0, 30),
                    "등급",
                    24,
                    TextColor3=WHITE,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=4,
                ),
                "Title": T(
                    "TextLabel",
                    U(0, 0, 0.66, 30),
                    U(1, 0, 0, 40),
                    "이름",
                    32,
                    TextColor3=WHITE,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=4,
                ),
                "Detail": T(
                    "TextLabel",
                    U(0, 0, 0.66, 72),
                    U(1, 0, 0, 52),
                    "설명",
                    20,
                    TextColor3=CREAM,
                    TextStrokeColor3=PLUM,
                    TextStrokeTransparency=0,
                    ZIndex=4,
                ),
            },
            AnchorPoint=[0.5, 0.5],
            BackgroundTransparency=1,
            Visible=False,
            ZIndex=12,
        ),
        "ShopPanel": E("Frame", U(0.5, 0, 0.5, 0), U(0.86, 0, 0.78, 0), shop, **mid),
        "IndexPanel": E("Frame", U(0.5, 0, 0.5, 0), U(0.88, 0, 0.82, 0), index, **mid),
    }

