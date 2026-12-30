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
W["Lobby"]=P([LOBBY_HALF*2,4,LOBBY_LEN],[0,-2,LOBBY_LEN/2],(158,150,130),"Limestone")
W["Road"]=P([44,0.2,LOBBY_LEN],[0,0.1,LOBBY_LEN/2],(178,168,146),"Sand")
W["Spawn"]=P([16,1,16],[0,0.3,60],(170,105,120),cls="SpawnLocation",Neutral=True,Duration=0)
deco={"$className":"Folder"}
for s,n in((-1,"L"),(1,"R")):
    deco["Fence"+n]=P([3,12,LOBBY_LEN],[s*(LOBBY_HALF+1.5),6,LOBBY_LEN/2],(112,84,60),"WoodPlanks")
    deco["FenceTop"+n]=border([3,50,LOBBY_LEN],[s*(LOBBY_HALF+1.5),37,LOBBY_LEN/2])
    deco["Front"+n]=P([LOBBY_HALF-HALF,WALL_H,6],[s*(LOBBY_HALF+HALF)/2,WALL_H/2,-3],(112,84,60),"Ground");deco["FrontCap"+n]=P([LOBBY_HALF-HALF,3,8],[s*(LOBBY_HALF+HALF)/2,WALL_H+1.5,-3],(84,110,66),"Grass")
    for j,z in enumerate((12,85,155,225)):
        x=s*(LOBBY_HALF-9);deco[f"Tree{n}{j}"]=P([3,13,3],[x,6.5,z],(98,72,52),"Wood");deco[f"Leaf{n}{j}"]=P([14,11,14],[x,16,z],(88,116,72),"LeafyGrass")
deco["FenceBack"]=P([LOBBY_HALF*2,12,3],[0,6,LOBBY_LEN+1.5],(112,84,60),"WoodPlanks");deco["FenceBackTop"]=border([LOBBY_HALF*2,50,3],[0,37,LOBBY_LEN+1.5])
W["LobbyDeco"]=deco
# 이름, 바닥(색, 재질), 벽(색, 재질), 벽 윗단(색, 재질), 벽 기둥(색, 재질)
Z=[("장난감 언덕",((96,124,76),"Grass"),((116,86,62),"Ground"),((84,112,64),"Grass"),((98,72,52),"Mud")),
   ("과일 유적",((172,150,112),"Sand"),((168,138,96),"Brick"),((186,160,116),"Sandstone"),((150,120,82),"Sandstone")),
   ("동물 협곡",((150,166,178),"Snow"),((116,148,170),"Glacier"),((176,190,200),"Snow"),((98,134,160),"Ice")),
   ("별빛 동굴",((74,66,98),"Slate"),((56,48,74),"Basalt"),((92,72,120),"Slate"),((104,78,138),"Basalt"))]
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
            if i==3: f[f"Gem{n}{k}"]=R([2.4,7,2.4],[s*(HALF-5),4+k%3*6,zz-18],(150,120,200),30*k,s*32,"Neon",CanCollide=False)
    f["Line"]=P([HALF*2,0.14,3],[0,0.12,z0-1.5],rib[0],rib[1],CanCollide=False)
    f["SignPost"]=P([1.5,8,1.5],[-34,4,z0-6],(98,72,52),"Wood");f["Sign"]=P([14,6,1],[-34,10,z0-6],(176,160,130),"Wood",attrs={"Label":f"{i+1}구역 · {name}","LabelHeight":5,"LabelSize":3})
    f["Den"]=P([22,1,18],[0,0.5,z0-238],*rib)
    for j,(nx,nz,luck) in enumerate(((-25,-105,1),(25,-155,1.6),(0,-205,2.6))): f[f"Nest{j+1}"]=P([13,1.4,13],[nx,0.7,z0+nz],(132,96,64),"Wood",attrs={"Luck":luck})
    for j,(dx,dz) in enumerate(((-52,-45),(54,-72),(-56,-128),(50,-190),(16,-60),(-14,-132))): # 도망칠 때 피해야 하는 장애물
        n=f"Deco{j+1}"
        if i==0: f[n]=P([2.4,9,2.4],[dx,4.5,z0+dz],(98,72,52),"Wood");f[n+"Top"]=P([9,7,9],[dx,12,z0+dz],(80,108,64),"LeafyGrass",CanCollide=False)
        elif i==1: f[n]=P([6,5+j%3*3,6],[dx,2.5+j%3*1.5,z0+dz],*cap)
        elif i==2: f[n]=R([4,12+j%3*3,4],[dx,5,z0+dz],rib[0],35*j,10,"Ice")
        else: f[n]=R([7,6,7],[dx,2.5,z0+dz],rib[0],25*j,12,"Basalt")
    W[f"Zone{i+1}"]=f
f=W["Zone4"]
f["EndWall"]=P([HALF*2+12,WALL_H+16,6],[0,(WALL_H+16)/2,end-3],(56,48,74),"Basalt")
for k in range(9): # 출발점에서 보이는 최종 목표
    a=math.pi*k/8;f[f"Arch{k+1}"]=R([13,5,3],[math.cos(a)*36,5+math.sin(a)*36,end+1],[(170,96,110),(178,132,84),(176,166,102),(104,156,116),(98,140,172)][k%5],0,math.degrees(a)+90,"Neon",CanCollide=False)
plots={"$className":"Folder"}
pc=[(158,104,118),(98,128,148),(112,136,92),(166,128,84),(122,106,148),(92,136,126)]
for i in range(6):
    side=-1 if i%2==0 else 1;z=44+78*(i//2);cx=side*91
    p={"$className":"Folder","$attributes":{"Owner":{"Float64":0},"OwnerName":{"String":""},"Income":{"Float64":0}}}
    p["Base"]=P([70,1,62],[cx,0.5,z],pc[i])
    p["Sign"]=P([1,3,20],[side*127,11,z],(176,166,146),"WoodPlanks")
    p["Front"]=P([1,0.2,20],[side*49,0.2,z],pc[i],Transparency=1,CanCollide=False)
    for k in range(60): # 한 줄에 10칸씩 6줄
        row_,colm=divmod(k,10);h=1+row_*1.4
        p[f"Slot{k+1}"]=P([6,h,5.2],[side*(63+row_*11),1+h/2,z-26.1+colm*5.8],(176,166,146),"WoodPlanks")
    # 진열대 바로 앞 모서리의 상점 가판대
    c=P([4,4,12],[side*50,2,z+37],(200,200,200));c["OpenShop"]={"$className":"ProximityPrompt","$properties":{"ActionText":"열기","ObjectText":"상점","RequiresLineOfSight":False,"MaxActivationDistance":14}}
    c["$attributes"]={"Label":{"String":"상점"},"LabelHeight":{"Float64":7},"LabelSize":{"Float64":2.4}}
    p["ShopCounter"]=c;p["ShopRoof"]=P([8,1,16],[side*50,9,z+37],(230,230,230))
    for q,dz in enumerate((-7,7)): p[f"ShopPole{q+1}"]=P([1,9,1],[side*50,4.5,z+37+dz],(170,170,170))
    plots[f"Plot{i+1}"]=p
W["Plots"]=plots
F=lambda v:{"Float64":v}
cfg={"RestLength":8,"RestRadius":2.6,"SlipGrace":0.15,"BaseSpeed":22,"SpeedPerLevel":1.2,"MaxLevel":25,"ClumpSpeed":0.62,"TugForce":55,"SnapKick":32,"MonsterSpeed":1,"MonsterWake":0.8,"MonsterReach":6,"MonsterCatchUp":1.3,"MonsterCatchDistance":45,"ScreenShake":1,"SpeedLines":1,"SpeedView":1,"NestRespawn":6,"AiWait":4,"ZoneHalfWidth":HALF}
L=lambda f:{"$path":"src/"+f}
# 로블록스 공식 계정이 올린 소리(2026-12-30 확인). 0은 빈 자리: 스튜디오에서 SoundId를 넣으면 재생됩니다.
SOUNDS={"Click":(15675059323,0.4,False),"Open":(15675028888,0.35,False),"Grab":(15675055424,0.6,False),"Stretch":(12222106,0.5,False),"Slip":(12222103,0.7,False),
 "MonsterWake":(9120031442,0.7,False),"Heartbeat":(12221944,0.6,False),"Wind":(15675021174,0.5,True),"Deliver":(12222253,0.5,False),"Coin":(127645268874265,0.4,False),"Buy":(10066947742,0.5,False),
 "LobbyMusic":(15675069601,0.25,True),"ChaseMusic":(0,0.5,True),"Death":(0,0.6,False)}
proj={"name":"MallangiStage2","tree":{"$className":"DataModel",
"ReplicatedStorage":{"$className":"ReplicatedStorage","Shared":{"$className":"Folder","Catalog":L("shared/Catalog.luau"),"Rules":L("shared/Rules.luau"),"Looks":L("shared/Looks.luau"),"MallangiConfig":{"$className":"Configuration","$attributes":{**{k:F(v) for k,v in cfg.items()},"CurrencyName":{"String":"코인"}}}}},
"ServerScriptService":{"$className":"ServerScriptService","Mallangi":{"$className":"Folder","Main":L("server/Main.server.luau"),"Carry":L("server/Carry.luau"),"Monsters":L("server/Monsters.luau"),"Shop":L("server/Shop.luau")}},
"StarterPlayer":{"$className":"StarterPlayer","$properties":{"CharacterWalkSpeed":22},"StarterPlayerScripts":{"$className":"StarterPlayerScripts","Visuals":L("client/Visuals.client.luau"),"Hud":L("client/Hud.client.luau"),"Avatars":L("client/Avatars.luau"),"Portrait":L("client/Portrait.luau"),"Effects":L("client/Effects.client.luau")}},
"StarterGui":{"$className":"StarterGui","MallangiUI":ui()},
"Lighting":{"$className":"Lighting","$properties":{"Ambient":[0.4,0.38,0.4],"OutdoorAmbient":[0.46,0.45,0.47],"Brightness":1.5,"ClockTime":15.6,"ExposureCompensation":-0.15,"EnvironmentDiffuseScale":0.6,"EnvironmentSpecularScale":0.2},
 "Calm":{"$className":"ColorCorrectionEffect","$properties":{"Saturation":-0.12,"Contrast":0.04,"Brightness":-0.03}},
 "Haze":{"$className":"Atmosphere","$properties":{"Density":0.28,"Haze":1.2,"Glare":0,"Color":[0.7,0.72,0.74],"Decay":[0.5,0.5,0.54]}}},
"SoundService":{"$className":"SoundService","MallangiSounds":{"$className":"Folder",**{n:{"$className":"Sound","$properties":{"SoundId":f"rbxassetid://{i}" if i else "","Volume":v,"Looped":l}} for n,(i,v,l) in SOUNDS.items()}}},
"Workspace":{"$className":"Workspace","$properties":{"StreamingEnabled":False},"World":W}}}
json.dump(proj,open("default.project.json","w"),ensure_ascii=False,indent=1)
