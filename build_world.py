import json, math
from build_ui import ui
def P(size,pos,color,mat="SmoothPlastic",attrs=None,**kw):
    d={"$className":kw.pop("cls","Part"),"$properties":{"Anchored":True,"Size":size,"CFrame":pos+[1,0,0,0,1,0,0,0,1],"Color":[round(c/255,4) for c in color],"Material":mat,"TopSurface":"Smooth","BottomSurface":"Smooth",**kw}}
    if attrs: d["$attributes"]={k:({"String":v} if isinstance(v,str) else {"Float64":v}) for k,v in attrs.items()}
    return d
def R(size,pos,color,ry,rz,mat="SmoothPlastic",**kw): # 기울인 장식
    d=P(size,pos,color,mat,**kw);a,b=math.radians(ry),math.radians(rz);ca,sa,cb,sb=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
    d["$properties"]["CFrame"]=pos+[round(v,5) for v in (ca*cb,-ca*sb,sa, sb,cb,0, -sa*cb,sa*sb,ca)];return d
HALF,LOBBY_HALF,LOBBY_LEN,ZONE_LEN,OUT=100,150,240,120,900 # 구역 폭의 절반, 로비 폭의 절반, 로비 길이, 구역 길이, 경계 밖까지 이어지는 바닥 폭
def border(size,pos): return P(size,pos,(255,255,255),Transparency=1,CastShadow=False) # 보이지 않는 경계
def checker(f,z0,length,half,color,mat): # 걸어 다닐 수 있는 곳만 바둑무늬: 경계를 눈으로 짐작할 수 있습니다
    light=tuple(min(255,int(c+(255-c)*0.22)) for c in color);n=0
    for r in range(length//20):
        for c in range(half//10):
            if (r+c)%2==0:
                n+=1;f[f"Tile{n}"]=P([20,0.1,20],[-half+10+c*20,0.02,z0-10-r*20],light,mat,CanCollide=False,CastShadow=False)
W={"$className":"Folder"}
Z=[("말랑 언덕",(150,215,130),"Grass",(110,175,95)),("버터 사막",(250,215,130),"Sand",(225,170,85)),("빙수 벌판",(200,235,250),"Snow",(120,185,225)),("별빛 땅",(125,100,195),"Slate",(70,50,130))]
W["Lobby"]=P([OUT,4,LOBBY_LEN+200],[0,-2,(LOBBY_LEN+200)/2],(255,226,150))
deco={"$className":"Folder"};checker(deco,LOBBY_LEN,LOBBY_LEN,LOBBY_HALF,(255,226,150),"SmoothPlastic")
for j,(x,z) in enumerate(((-185,40),(190,70),(-200,130),(205,160),(-180,215),(185,230),(-60,275),(70,285),(0,300))): # 경계 밖 풍경
    deco[f"Tree{j}"]=P([3,14,3],[x,7,z],(150,100,60),"Wood",CanCollide=False);deco[f"Leaf{j}"]=P([18,14,18],[x,18,z],((255,160,190),(150,215,130),(255,205,120))[j%3],CanCollide=False)
W["LobbyDeco"]=deco
W["Road"]=P([44,0.2,LOBBY_LEN],[0,0.1,LOBBY_LEN/2],(255,248,227))
W["Spawn"]=P([16,1,16],[0,0.3,60],(255,134,171),cls="SpawnLocation",Neutral=True,Duration=0)
b={"$className":"Folder"};end=-ZONE_LEN*4;H=60
b["Back"]=border([LOBBY_HALF*2,H,2],[0,H/2,LOBBY_LEN+1]);b["End"]=border([HALF*2,H,2],[0,H/2,end-1])
for s,n in((-1,"L"),(1,"R")):
    b["Lobby"+n]=border([2,H,LOBBY_LEN],[s*(LOBBY_HALF+1),H/2,LOBBY_LEN/2]);b["Front"+n]=border([LOBBY_HALF-HALF,H,2],[s*(LOBBY_HALF+HALF)/2,H/2,-1]);b["Zones"+n]=border([2,H,-end],[s*(HALF+1),H/2,end/2])
W["Boundary"]=b
for i,(name,col,mat,dark) in enumerate(Z):
    z0=-ZONE_LEN*i;f={"$className":"Folder"};tail=300 if i==3 else 0
    f["Ground"]=P([OUT,4,ZONE_LEN+tail],[0,-2,z0-(ZONE_LEN+tail)/2],col,mat)
    checker(f,z0,ZONE_LEN,HALF,col,mat)
    f["Line"]=P([HALF*2,0.12,3],[0,0.1,z0-1.5],dark,CanCollide=False)
    f["SignPost"]=P([1.5,8,1.5],[-34,4,z0-4],(150,100,60),"Wood");f["Sign"]=P([14,6,1],[-34,10,z0-4],(255,248,227),"Wood",attrs={"Label":f"{i+1}구역 · {name}","LabelHeight":5,"LabelSize":3})
    f["Den"]=P([20,1,20],[0,0.5,z0-104],dark)
    for j,nx in enumerate((-58,0,58)): f[f"Nest{j+1}"]=P([13,1.4,13],[nx,0.7,z0-(84 if nx else 78)],(201,138,85),"Wood")
    spots=[(-80,-30,1),(82,-42,1),(-30,-52,1),(40,-28,1),(-84,-66,1),(-150,-30,2),(160,-60,2),(-190,-90,2.4),(200,-20,2.4),(-240,-55,3),(250,-95,3)]
    for j,(dx,dz,k) in enumerate(spots):
        n=f"Deco{j+1}";h=(7+j%4*2)*k;solid={"CanCollide":abs(dx)<HALF and i!=3}
        if i==0: f[n]=P([2*k,h,2*k],[dx,h/2,z0+dz],(150,100,60),"Wood",**solid);f[n+"Top"]=P([9*k,7*k,9*k],[dx,h+3*k,z0+dz],(90,185,80),"Grass",**solid)
        elif i==1:
            for q in range(3): f[n+"abc"[q]]=P([(12-q*4)*k,h/3,(12-q*4)*k],[dx,h/6+q*h/3,z0+dz],(255,228-q*14,92),**solid)
        elif i==2:
            for q,(a,c) in enumerate(((0,-14),(40,12),(80,4))): f[n+"abc"[q]]=R([3*k,h*(1.7-q*.35),3*k],[dx+(q-1)*3*k,h*.7,z0+dz],(170,230,255),a,c,"Ice",**solid)
        else: f[n]=R([9*k,6*k,9*k],[dx,14+j%5*3*k,z0+dz],(95,75,165),j*30,14,"Slate",**solid);f[n+"Star"]=R([3*k,3*k,3*k],[dx,14+j%5*3*k+7*k,z0+dz],(255,240,120),45,45,"Neon",**solid)
    W[f"Zone{i+1}"]=f
f=W["Zone4"]
for k in range(9): # 출발점에서 보이는 최종 목표: 경계 밖의 큰 무지개 별문
    a=math.pi*k/8;f[f"Arch{k+1}"]=R([27,10,8],[math.cos(a)*80,8+math.sin(a)*88,end-70],[(255,120,150),(255,190,90),(255,240,120),(130,230,150),(120,200,255)][k%5],0,math.degrees(a)+90,"Neon",CanCollide=False)
plots={"$className":"Folder"}
pc=[(255,134,171),(140,205,240),(170,220,130),(255,190,110),(190,160,235),(130,220,200)]
for i in range(6):
    side=-1 if i%2==0 else 1;z=50+70*(i//2);cx=side*92
    p={"$className":"Folder","$attributes":{"Owner":{"Float64":0},"OwnerName":{"String":""},"Income":{"Float64":0}}}
    p["Base"]=P([56,1,46],[cx,0.5,z],pc[i])
    p["Sign"]=P([1,3,20],[side*119,8,z],(255,248,227))
    p["Front"]=P([1,0.2,20],[side*58,0.2,z],pc[i],Transparency=1,CanCollide=False)
    for k in range(12):
        row_,colm=divmod(k,4);h=1.6+row_*1.6
        p[f"Slot{k+1}"]=P([6,h,6],[side*(78+row_*15),1+h/2,z-16.5+colm*11],(255,248,227))
    # 진열대 바로 앞 모서리의 상점 가판대
    c=P([4,4,12],[side*61,2,z+30],(200,200,200));c["OpenShop"]={"$className":"ProximityPrompt","$properties":{"ActionText":"열기","ObjectText":"상점","RequiresLineOfSight":False,"MaxActivationDistance":14}}
    c["$attributes"]={"Label":{"String":"상점"},"LabelHeight":{"Float64":7},"LabelSize":{"Float64":2.4}}
    p["ShopCounter"]=c;p["ShopRoof"]=P([8,1,16],[side*61,9,z+30],(230,230,230))
    for q,dz in enumerate((-7,7)): p[f"ShopPole{q+1}"]=P([1,9,1],[side*61,4.5,z+30+dz],(170,170,170))
    plots[f"Plot{i+1}"]=p
W["Plots"]=plots
F=lambda v:{"Float64":v}
cfg={"RestLength":8,"RestRadius":2.6,"SlipGrace":0.15,"BaseSpeed":22,"SpeedPerLevel":1.2,"MaxLevel":25,"ClumpSpeed":0.62,"TugForce":55,"SnapKick":32,"MonsterSpeed":1,"MonsterWake":0.8,"MonsterReach":6,"NestRespawn":6,"AiWait":4,"ZoneHalfWidth":HALF}
L=lambda f:{"$path":"src/"+f}
proj={"name":"MallangiStage2","tree":{"$className":"DataModel",
"ReplicatedStorage":{"$className":"ReplicatedStorage","Shared":{"$className":"Folder","Catalog":L("shared/Catalog.luau"),"Rules":L("shared/Rules.luau"),"Looks":L("shared/Looks.luau"),"MallangiConfig":{"$className":"Configuration","$attributes":{**{k:F(v) for k,v in cfg.items()},"CurrencyName":{"String":"코인"}}}}},
"ServerScriptService":{"$className":"ServerScriptService","Mallangi":{"$className":"Folder","Main":L("server/Main.server.luau"),"Carry":L("server/Carry.luau"),"Monsters":L("server/Monsters.luau"),"Shop":L("server/Shop.luau")}},
"StarterPlayer":{"$className":"StarterPlayer","$properties":{"CharacterWalkSpeed":22},"StarterPlayerScripts":{"$className":"StarterPlayerScripts","Visuals":L("client/Visuals.client.luau"),"Hud":L("client/Hud.client.luau"),"Avatars":L("client/Avatars.luau")}},
"StarterGui":{"$className":"StarterGui","MallangiUI":ui()},
"Lighting":{"$className":"Lighting","$properties":{"Ambient":[0.55,0.52,0.55],"OutdoorAmbient":[0.62,0.6,0.62],"Brightness":2,"ClockTime":13.5}},
"Workspace":{"$className":"Workspace","$properties":{"StreamingEnabled":False},"World":W}}}
json.dump(proj,open("default.project.json","w"),ensure_ascii=False,indent=1)
