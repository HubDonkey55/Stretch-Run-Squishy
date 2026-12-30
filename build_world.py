import json, math
from build_ui import ui
def P(size,pos,color,mat="SmoothPlastic",attrs=None,**kw):
    d={"$className":kw.pop("cls","Part"),"$properties":{"Anchored":True,"Size":size,"CFrame":pos+[1,0,0,0,1,0,0,0,1],"Color":[round(c/255,4) for c in color],"Material":mat,"TopSurface":"Smooth","BottomSurface":"Smooth",**kw}}
    if attrs: d["$attributes"]={k:({"String":v} if isinstance(v,str) else {"Float64":v}) for k,v in attrs.items()}
    return d
def R(size,pos,color,ry,rz,mat="SmoothPlastic",**kw): # 기울인 장식
    d=P(size,pos,color,mat,**kw);a,b=math.radians(ry),math.radians(rz);ca,sa,cb,sb=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
    d["$properties"]["CFrame"]=pos+[round(v,5) for v in (ca*cb,-ca*sb,sa, sb,cb,0, -sa*cb,sa*sb,ca)];return d
HALF,LOBBY_HALF,LOBBY_LEN,ZONE_LEN=75,150,255,255 # 월드 폭의 절반(양옆 둥지에서 벽까지 50), 로비 폭의 절반, 로비 길이, 구역 길이
WALL_H=34
def border(size,pos): return P(size,pos,(255,255,255),Transparency=1,CastShadow=False) # 담 위의 보이지 않는 경계
W={"$className":"Folder"}
W["Lobby"]=P([LOBBY_HALF*2,4,LOBBY_LEN],[0,-2,LOBBY_LEN/2],(242,226,209),"SmoothPlastic") # 베이커리 마을 광장: 크림 바닥
W["Road"]=P([44,0.2,LOBBY_LEN],[0,0.1,LOBBY_LEN/2],(239,199,207),"SmoothPlastic") # 분홍 젤리 길
W["Spawn"]=P([16,1,16],[0,0.3,60],(228,161,182),cls="SpawnLocation",Neutral=True,Duration=0)
deco={"$className":"Folder"}
for s,n in((-1,"L"),(1,"R")):
    deco["Fence"+n]=P([3,12,LOBBY_LEN],[s*(LOBBY_HALF+1.5),6,LOBBY_LEN/2],(100,85,72),"WoodPlanks")
    deco["FenceTop"+n]=border([3,50,LOBBY_LEN],[s*(LOBBY_HALF+1.5),37,LOBBY_LEN/2])
    fw=LOBBY_HALF-HALF-6;fx=s*(LOBBY_HALF+HALF+6)/2 # 1구역 벽과 겹쳐 깜빡이지 않게 벽 두께만큼 비웁니다
    deco["Front"+n]=P([fw,WALL_H,6],[fx,WALL_H/2,-3],(100,85,72),"Ground");deco["FrontCap"+n]=P([fw,3,8],[fx,WALL_H+1.5,-3],(86,100,76),"Grass")
    for j,z in enumerate((12,85,155,225)):
        x=s*(LOBBY_HALF-9);deco[f"Tree{n}{j}"]=P([3,13,3],[x,6.5,z],(88,73,62),"Wood");deco[f"Leaf{n}{j}"]=P([14,11,14],[x,16,z],(91,106,82),"LeafyGrass")
deco["FenceBack"]=P([LOBBY_HALF*2,12,3],[0,6,LOBBY_LEN+1.5],(100,85,72),"WoodPlanks");deco["FenceBackTop"]=border([LOBBY_HALF*2,50,3],[0,37,LOBBY_LEN+1.5])
# 로비 안내 시설(연출): 훈련 구역·일일 보상·환생·도감 간판. 실제 기능은 UI/상점에서 열립니다.
for name,x,z,color,label in (("TrainSign",-34,18,(135,195,173),"훈련 구역\n양끝을 잡고 쭈욱!"),("DailySign",34,18,(220,196,135),"일일 보상\n준비 중"),("RebirthSign",-34,238,(196,174,231),"환생\n준비 중"),("IndexSign",34,238,(158,196,227),"말랑이 도감\n60종 수집")):
    deco[name+"Post"]=P([1.5,9,1.5],[x,4.5,z],(132,104,88),"Wood")
    deco[name]=P([18,7,1],[x,11,z],color,"SmoothPlastic",attrs={"Label":label,"LabelHeight":5,"LabelSize":2.6})
for j,(x,z) in enumerate(((-26,95),(26,125),(-26,160),(26,195))): # 캔디 가로등
    deco[f"CandyPole{j}"]=P([1.2,13,1.2],[x,6.5,z],(255,255,255),"SmoothPlastic")
    deco[f"CandyTop{j}"]=P([5,5,5],[x,15,z],[(228,161,182),(135,195,173),(220,196,135),(158,196,227)][j],"SmoothPlastic",CanCollide=False)
W["LobbyDeco"]=deco
# 이름, 바닥(색, 재질), 벽(색, 재질), 벽 윗단(색, 재질), 벽 기둥(색, 재질)
Z=[("베이커리 마을",((238,215,195),"SmoothPlastic"),((236,189,200),"SmoothPlastic"),((247,239,228),"SmoothPlastic"),((180,145,120),"Wood")),
   ("과일 정원",((193,218,177),"Grass"),((229,199,166),"SmoothPlastic"),((240,232,205),"SmoothPlastic"),((124,105,86),"Wood")),
   ("동물 협곡",((215,229,240),"Snow"),((169,194,216),"Glacier"),((239,247,250),"Snow"),((134,164,191),"Ice")),
   ("별빛 동굴",((104,96,134),"Slate"),((77,71,102),"Basalt"),((159,142,198),"Slate"),((128,114,161),"Basalt"))]
end=-ZONE_LEN*len(Z)
for i,(name,floor,wall,cap,rib) in enumerate(Z):
    z0=-ZONE_LEN*i;mid=z0-ZONE_LEN/2;f={"$className":"Folder"}
    f["Ground"]=P([HALF*2+12,4,ZONE_LEN],[0,-2,mid],*floor)
    f["Path"]=P([26,0.12,ZONE_LEN],[0,0.05,mid],tuple(int(c*0.88) for c in floor[0]),floor[1],CanCollide=False,CastShadow=False)
    for s,n in((-1,"L"),(1,"R")):
        f["Wall"+n]=P([6,WALL_H,ZONE_LEN],[s*(HALF+3),WALL_H/2,mid],*wall);f["Cap"+n]=P([9,3,ZONE_LEN],[s*(HALF+3.5),WALL_H+1.5,mid],*cap)
        for k in range(6): # 달릴 때 옆으로 스쳐 지나가며 속도감을 주는 기둥
            zz=z0-22-k*42;h=WALL_H-4-(k%3)*4
            if i==2: f[f"Rib{n}{k}"]=R([7,h,7],[s*(HALF-1),h/2-1,zz],rib[0],20*k,-s*7,rib[1])
            else: f[f"Rib{n}{k}"]=P([5,h,9],[s*(HALF-1),h/2,zz],*rib)
            if i==0: f[f"Tuft{n}{k}"]=P([7,2,11],[s*(HALF-1),h+1,zz],*cap)
            if i==1: f[f"Block{n}{k}"]=P([7,3,11],[s*(HALF-1),h+1.5,zz],*cap)
            if i==3: f[f"Gem{n}{k}"]=R([2.4,7,2.4],[s*(HALF-5),4+k%3*6,zz-18],(155,138,182),30*k,s*32,"SmoothPlastic",CanCollide=False)
    f["Line"]=P([HALF*2,0.14,3],[0,0.12,z0-1.5],rib[0],rib[1],CanCollide=False)
    f["SignPost"]=P([1.5,8,1.5],[-34,4,z0-6],(88,73,62),"Wood");f["Sign"]=P([14,6,1],[-34,10,z0-6],(166,157,140),"Wood",attrs={"Label":f"{i+1}구역 · {name}","LabelHeight":5,"LabelSize":3})
    # 몬스터 집은 자기가 지키는 둥지보다 안쪽(출구 반대편)에 둡니다. 앞을 막지 않고 뒤에서 쫓게 하려는 배치입니다.
    f["Den"]=P([22,1,18],[0,0.5,z0-238],*rib,attrs={"Guards":3})
    f["Den2"]=P([18,1,16],[50,0.5,z0-186],*rib,attrs={"Guards":2})
    f["Den3"]=P([18,1,16],[-50,0.5,z0-136],*rib,attrs={"Guards":1})
    for j,(nx,nz,luck) in enumerate(((-25,-105,1),(25,-155,1.6),(0,-205,2.6))): f[f"Nest{j+1}"]=P([13,1.4,13],[nx,0.7,z0+nz],(117,97,79),"Wood",attrs={"Luck":luck})
    for j,(dx,dz) in enumerate(((-52,-45),(54,-72),(-56,-128),(50,-190),(16,-60),(-14,-132))): # 도망칠 때 피해야 하는 장애물
        n=f"Deco{j+1}"
        if i==0: # 거대 도넛·케이크·캔디 기둥
            cols=[(231,174,193),(231,212,174),(189,219,236),(205,240,213),(229,193,166),(229,212,243)]
            f[n]=P([3,11,3],[dx,5.5,z0+dz],(255,255,255),"SmoothPlastic");f[n+"Top"]=P([10,4,10],[dx,12.5,z0+dz],cols[j],"SmoothPlastic",CanCollide=False);f[n+"Icing"]=P([10.6,1.6,10.6],[dx,14.6,z0+dz],(250,239,243),"SmoothPlastic",CanCollide=False)
        elif i==1: # 과일 나무
            cols=[(227,158,163),(218,176,127),(190,209,151),(222,206,143),(199,166,229),(231,174,196)]
            f[n]=P([2.6,10,2.6],[dx,5,z0+dz],(123,101,82),"Wood");f[n+"Top"]=P([11,9,11],[dx,14,z0+dz],cols[j],"LeafyGrass",CanCollide=False)
        elif i==2: f[n]=R([4,12+j%3*3,4],[dx,5,z0+dz],rib[0],35*j,10,"Ice");f[n+"Top"]=P([6,3,6],[dx,11+j%3*2,z0+dz],(255,255,255),"Snow",CanCollide=False)
        else: f[n]=R([7,6,7],[dx,2.5,z0+dz],rib[0],25*j,12,"Basalt");f[n+"Top"]=R([2.2,5,2.2],[dx,7,z0+dz],(227,210,158),30*j,20,"SmoothPlastic",CanCollide=False)
    W[f"Zone{i+1}"]=f
f=W["Zone4"]
f["EndWall"]=P([HALF*2+12,WALL_H+16,6],[0,(WALL_H+16)/2,end-3],(56,48,74),"Basalt")
for k in range(9): # 출발점에서 보이는 최종 목표
    a=math.pi*k/8;f[f"Arch{k+1}"]=R([13,5,3],[math.cos(a)*36,5+math.sin(a)*36,end+1],[(153,113,120),(157,132,105),(159,154,119),(116,144,122),(115,138,155)][k%5],0,math.degrees(a)+90,"SmoothPlastic",CanCollide=False)
plots={"$className":"Folder"}
pc=[(236,189,203),(174,204,231),(185,220,190),(229,207,166),(213,197,238),(178,222,214)]
for i in range(6):
    side=-1 if i%2==0 else 1;z=44+78*(i//2);cx=side*91
    p={"$className":"Folder","$attributes":{"Owner":{"Float64":0},"OwnerName":{"String":""},"Income":{"Float64":0}}}
    p["Base"]=P([70,1,62],[cx,0.5,z],pc[i])
    p["Sign"]=P([1,3,20],[side*127,11,z],(169,164,153),"WoodPlanks")
    p["Front"]=P([1,0.2,20],[side*49,0.2,z],pc[i],Transparency=1,CanCollide=False)
    for k in range(60): # 한 줄에 10칸씩 6줄
        row_,colm=divmod(k,10);h=1+row_*1.4
        p[f"Slot{k+1}"]=P([6,h,5.2],[side*(63+row_*11),1+h/2,z-26.1+colm*5.8],(169,164,153),"WoodPlanks")
    # 진열대 바로 앞 모서리의 상점 가판대
    c=P([4,4,12],[side*50,2,z+37],(200,200,200));c["OpenShop"]={"$className":"ProximityPrompt","$properties":{"ActionText":"열기","ObjectText":"상점","RequiresLineOfSight":False,"MaxActivationDistance":14}}
    c["$attributes"]={"Label":{"String":"상점"},"LabelHeight":{"Float64":7},"LabelSize":{"Float64":2.4}}
    p["ShopCounter"]=c;p["ShopRoof"]=P([8,1,16],[side*50,9,z+37],(230,230,230))
    for q,dz in enumerate((-7,7)): p[f"ShopPole{q+1}"]=P([1,9,1],[side*50,4.5,z+37+dz],(170,170,170))
    plots[f"Plot{i+1}"]=p
W["Plots"]=plots
F=lambda v:{"Float64":v}
cfg={"RestLength":8,"RestRadius":2.6,"SlipGrace":0.15,"BaseSpeed":22,"SpeedPerLevel":1.2,"MaxLevel":25,"ClumpSpeed":0.62,"TugForce":55,"SnapKick":32,"MonsterSpeed":1,"MonsterWake":0.8,"MonsterReach":6,"MonsterCatchUp":1.3,"MonsterJoinGap":28,"MonsterJoinSpeed":0.85,"MonsterCatchDistance":45,"ScreenShake":1,"SpeedLines":1,"SpeedView":1,"NestRespawn":6,"AiWait":4,"ZoneHalfWidth":HALF}
DEV_SHOW_ALL=True # 개발 중에는 도감에서 모든 말랑이를 볼 수 있습니다. 출시 전에 False로 바꾸세요.
L=lambda f:{"$path":"src/"+f}
# 로블록스 공식 계정이 올린 소리(2026-12-30 확인). 0은 빈 자리: 스튜디오에서 SoundId를 넣으면 재생됩니다.
SOUNDS={"Click":(15675059323,0.4,False),"Open":(15675028888,0.35,False),"Grab":(15675055424,0.6,False),"Stretch":(12222106,0.5,False),"Slip":(12222103,0.7,False),
 "MonsterWake":(9120031442,0.7,False),"Heartbeat":(12221944,0.6,False),"Wind":(15675021174,0.5,True),"Deliver":(12222253,0.5,False),"Coin":(127645268874265,0.4,False),"Buy":(10066947742,0.5,False),
 "LobbyMusic":(15675069601,0.25,True),"ChaseMusic":(0,0.5,True),"Death":(0,0.6,False)}
proj={"name":"MallangiStage2","tree":{"$className":"DataModel",
"ReplicatedStorage":{"$className":"ReplicatedStorage","Shared":{"$className":"Folder","Catalog":L("shared/Catalog.luau"),"Rules":L("shared/Rules.luau"),"Looks":L("shared/Looks.luau"),"MallangiConfig":{"$className":"Configuration","$attributes":{**{k:F(v) for k,v in cfg.items()},"CurrencyName":{"String":"코인"},"DevShowAll":{"Bool":DEV_SHOW_ALL}}}}},
"ServerScriptService":{"$className":"ServerScriptService","Mallangi":{"$className":"Folder","Main":L("server/Main.server.luau"),"Carry":L("server/Carry.luau"),"Monsters":L("server/Monsters.luau"),"Shop":L("server/Shop.luau")}},
"StarterPlayer":{"$className":"StarterPlayer","$properties":{"CharacterWalkSpeed":22},"StarterPlayerScripts":{"$className":"StarterPlayerScripts","Visuals":L("client/Visuals.client.luau"),"Hud":L("client/Hud.client.luau"),"Avatars":L("client/Avatars.luau"),"Portrait":L("client/Portrait.luau"),"Effects":L("client/Effects.client.luau")}},
"StarterGui":{"$className":"StarterGui","MallangiUI":ui()},
"Lighting":{"$className":"Lighting","$properties":{"Ambient":[0.55,0.53,0.55],"OutdoorAmbient":[0.68,0.66,0.68],"Brightness":1.55,"ClockTime":14.2,"ExposureCompensation":0,"EnvironmentDiffuseScale":0.6,"EnvironmentSpecularScale":0.2},
 "Calm":{"$className":"ColorCorrectionEffect","$properties":{"Saturation":-0.08,"Contrast":0.02,"Brightness":0}},
 "Haze":{"$className":"Atmosphere","$properties":{"Density":0.12,"Haze":0.5,"Glare":0,"Color":[0.7,0.72,0.74],"Decay":[0.5,0.5,0.54]}}},
"SoundService":{"$className":"SoundService","MallangiSounds":{"$className":"Folder",**{n:{"$className":"Sound","$properties":{"SoundId":f"rbxassetid://{i}" if i else "","Volume":v,"Looped":l}} for n,(i,v,l) in SOUNDS.items()}}},
"Workspace":{"$className":"Workspace","$properties":{"StreamingEnabled":False},"World":W}}}
json.dump(proj,open("default.project.json","w"),ensure_ascii=False,indent=1)
