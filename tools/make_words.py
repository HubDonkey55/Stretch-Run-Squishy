# 문구가 정해진 큰 글씨를 그림 데이터(src/client/WordData.luau)로 만듭니다. 로블록스에 없는 한글 글꼴을 쓰기 위한 방법입니다.
# 실행: python tools/make_words.py 글꼴폴더   (Pillow 필요)
# 글꼴폴더에 둘 파일(모두 SIL 오픈 폰트 라이선스, https://github.com/google/fonts 의 ofl 폴더):
#   jua/Jua-Regular.ttf, blackhansans/BlackHanSans-Regular.ttf, dohyeon/DoHyeon-Regular.ttf
# 문구를 바꾸거나 더하려면 WORDS를 고치고 다시 실행합니다. 화면에서는 src/client/Words.luau로 씁니다.
import os, sys
from PIL import Image, ImageDraw, ImageFont
JUA, BLACK, HYEON = "Jua-Regular.ttf", "BlackHanSans-Regular.ttf", "DoHyeon-Regular.ttf"
WORDS = {  # 이름: (문구, 글꼴). 쓰임새는 사용자가 준 표: 주아=제목과 버튼, 검은고딕=도망쳐, 도현체=구역과 이벤트
    "run": ("도망쳐!", BLACK), "behind": ("바로 뒤에 있어요!", BLACK),
    "shop": ("상점", JUA), "bag": ("내 가방", JUA), "daily": ("일일 보상", JUA), "news": ("마을 소식", JUA), "newsNew": ("새 소식이 있어요!", JUA),
    "take": ("받기", JUA), "nice": ("좋아요!", JUA),
    "moonOn": ("달빛 박스가 나타났어요!", HYEON), "moonGone": ("달빛 박스가 사라졌어요", HYEON),
    "zone1": ("베이커리 마을", HYEON), "zone2": ("과일 정원", HYEON), "zone3": ("동물 협곡", HYEON), "zone4": ("별빛 동굴", HYEON),
}
SIZE, PAD = 64, 4
def encode(words, font):
    big = ImageFont.truetype(os.path.join(sys.argv[1], font), SIZE * 4)  # 크게 그려 줄이면 가장자리가 매끈합니다
    l, t, r, b = big.getbbox(words)
    im = Image.new("L", (r - l + PAD * 8, b - t + PAD * 8), 0); ImageDraw.Draw(im).text((PAD * 4 - l, PAD * 4 - t), words, font=big, fill=255)
    im = im.resize((round(im.width / 4), round(im.height / 4)), Image.LANCZOS)
    px = [round(v / 17) for v in im.tobytes()]; out, i = [], 0  # 진하기 16단계, 같은 값이 이어지는 만큼 묶습니다
    while i < len(px):
        n = 1
        while i + n < len(px) and px[i + n] == px[i] and n < 80: n += 1
        out.append(chr(65 + px[i]) + chr(41 + n)); i += n
    return im.width, im.height, "".join(out)
if __name__ == "__main__":
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); lines = []
    for name, (words, font) in WORDS.items():
        w, h, data = encode(words, font); assert "]]" not in data and "]=" not in data, name
        lines.append(f'\t{name} = {{ text = "{words}", w = {w}, h = {h}, data = [=[{data}]=] }},'); print(f"{name:9s} {words}  {w}x{h}  {len(data) / 1024:.1f}KB")
    with open(os.path.join(here, "src/client/WordData.luau"), "w", encoding="utf-8") as f:
        f.write("--!strict\n-- tools/make_words.py가 만든 글씨 그림입니다. 직접 고치지 마세요.\nreturn {\n" + "\n".join(lines) + "\n} :: { [string]: { text: string, w: number, h: number, data: string } }\n")
