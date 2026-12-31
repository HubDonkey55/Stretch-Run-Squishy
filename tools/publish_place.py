# 만들어진 .rbxlx를 로블록스에 게시합니다(Open Cloud Assets API). GitHub Actions가 실행합니다.
# 필요한 환경 변수: ROBLOX_API_KEY(비밀, universe의 publish 권한), ROBLOX_PLACE_ID(플레이스 번호)
import json, os, sys, time, urllib.error, urllib.request, uuid
API = os.environ.get("ROBLOX_API_BASE", "https://apis.roblox.com") + "/assets/v1/"
path = sys.argv[1]; key, place = os.environ.get("ROBLOX_API_KEY", ""), os.environ.get("ROBLOX_PLACE_ID", "")
if not key: sys.exit("ROBLOX_API_KEY가 없습니다. 저장소의 Settings > Secrets and variables > Actions에 넣어 주세요.")
if not place.isdigit(): sys.exit("ROBLOX_PLACE_ID가 없습니다. .github/workflows/publish.yml에 플레이스 번호를 넣어 주세요.")

def call(method, url, body=None, kind=None):
    req = urllib.request.Request(API + url, data=body, method=method, headers={"x-api-key": key, **({"Content-Type": kind} if kind else {})})
    try:
        with urllib.request.urlopen(req, timeout=120) as r: return json.load(r)
    except urllib.error.HTTPError as e: sys.exit(f"로블록스가 거절했습니다({e.code}): {e.read().decode(errors='replace')[:500]}")

edge = uuid.uuid4().hex
request = json.dumps({"assetId": int(place), "assetType": "Place", "published": True})
body = (f'--{edge}\r\nContent-Disposition: form-data; name="request"\r\n\r\n{request}\r\n'
        f'--{edge}\r\nContent-Disposition: form-data; name="fileContent"; filename="{os.path.basename(path)}"\r\nContent-Type: application/xml\r\n\r\n').encode()
with open(path, "rb") as f: body += f.read() + f"\r\n--{edge}--\r\n".encode()
op = call("PATCH", f"assets/{place}", body, f"multipart/form-data; boundary={edge}")
for _ in range(60):  # 로블록스가 처리할 때까지 최대 5분 기다립니다
    if op.get("done"): break
    time.sleep(float(os.environ.get("POLL_SECONDS", "5"))); op = call("GET", op["path"])
if not op.get("done"): sys.exit("5분이 지나도 게시가 끝나지 않았습니다. Creator Dashboard에서 확인해 주세요.")
if "error" in op: sys.exit(f"게시하지 못했습니다: {op['error']}")
done = op.get("response", {})
if not done.get("isPublished"): sys.exit(f"저장은 됐지만 게시되지 않았습니다: {done}")
print(f"게시했습니다: {os.path.basename(path)} -> 버전 {done.get('revisionId')}")

# 옛 버전 서버에 있는 사람들에게 업데이트를 알립니다(src/server/Update.luau가 받음). 실패해도 게시는 끝난 것이라 멈추지 않습니다.
# API 키에 messaging-service 권한이 없으면, 새 버전 서버가 처음 열릴 때 대신 알립니다.
universe, version = os.environ.get("ROBLOX_UNIVERSE_ID", ""), str(done.get("revisionId") or "")
if universe.isdigit() and version.isdigit():
    note = urllib.request.Request(os.environ.get("ROBLOX_API_BASE", "https://apis.roblox.com") + f"/cloud/v2/universes/{universe}:publishMessage", method="POST",
                                  data=json.dumps({"topic": "GameUpdate", "message": version}).encode(), headers={"x-api-key": key, "Content-Type": "application/json"})
    try:
        urllib.request.urlopen(note, timeout=30).close(); print("업데이트 알림을 보냈습니다")
    except urllib.error.HTTPError as e: print(f"업데이트 알림은 보내지 못했습니다({e.code}). API 키에 메시지 권한이 있는지 확인해 주세요. 새 서버가 열리면 대신 알립니다.")
    except OSError as e: print(f"업데이트 알림은 보내지 못했습니다: {e}. 새 서버가 열리면 대신 알립니다.")
