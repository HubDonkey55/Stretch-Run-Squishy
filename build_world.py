import json
def P(size,pos,color,mat="SmoothPlastic",attrs=None,**kw):
    d={"$className":kw.pop("cls","Part"),"$properties":{"Anchored":True,"Size":size,"CFrame":pos+[1,0,0,0,1,0,0,0,1],"Color":[round(c/255,4) for c in color],"Material":mat,"TopSurface":"Smooth","BottomSurface":"Smooth",**kw}}
    if attrs: d["$attributes"]={k:({"String":v} if isinstance(v,str) else {"Float64":v}) for k,v in attrs.items()}
    return d
W={"$className":"Folder"}
Z=[("말랑 언덕",(150,215,130),"Grass",(110,175,95)),("버터 사막",(250,215,130),"Sand",(225,170,85)),("빙수 동굴",(190,230,250),"Snow",(120,185,225)),("별빛 하늘섬",(105,85,175),"Slate",(70,50,130))]
W["Plaza"]=P([150,4,150],[0,-2,75],(255,226,150),"SmoothPlastic")
W["Road"]=P([30,0.2,150],[0,0.1,75],(255,248,227))
W["Spawn"]=P([12,1,12],[0,0.3,30],(255,134,171),cls="SpawnLocation",Neutral=True,Duration=0)
def R(size,pos,color,ry,rz,mat="SmoothPlastic",**kw): # 기울인 장식
    import math
    d=P(size,pos,color,mat,**kw);a,b=math.radians(ry),math.radians(rz);ca,sa,cb,sb=math.cos(a),math.sin(a),math.cos(b),math.sin(b)
    d["$properties"]["CFrame"]=pos+[round(v,5) for v in (ca*cb,-ca*sb,sa, sb,cb,0, -sa*cb,sa*sb,ca)];return d
def checker(f,z0,length,color,mat): # 바닥 바둑무늬
    light=tuple(min(255,int(c+(255-c)*0.22)) for c in color);n=0
    for r in range(int(length/15)):
        for c in range(10):
            if (r+c)%2==0:
                n+=1;f[f"Tile{n}"]=P([15,0.1,15],[-67.5+c*15,0.02,z0-7.5-r*15],light,mat,CanCollide=False,CastShadow=False)
def sides(f,z0,length,wall,trim): # 구역 색이 멀리서도 보이는 높은 옆벽
    for s,n in((-1,"L"),(1,"R")):
        f["Side"+n]=P([2,38,length],[s*76,19,z0-length/2],wall);f["Trim"+n]=P([5,3,length],[s*76,39.5,z0-length/2],trim)
plaza={"$className":"Folder"};checker(plaza,150,150,(255,226,150),"SmoothPlastic");sides(plaza,150,150,(255,160,185),(255,214,90));W["PlazaDeco"]=plaza
W["BackWall"]=P([154,24,2],[0,12,151],(255,134,171))
W["EndWall"]=P([154,60,2],[0,30,-481],(45,30,95))
gates={"$className":"Folder"}
gx=[0,30,-30,20];need=[1.3,1.5,1.7,1.85]
for i,(name,col,mat,wall) in enumerate(Z):
    z0=-120*i;f={"$className":"Folder"}
    f["Ground"]=P([150,4,120],[0,-2,z0-60],col,mat)
    half=7;x=gx[i]
    lw=(x-half)+75;rw=75-(x+half)
    trim=[(90,200,80),(255,235,150),(255,255,255),(230,90,210)][i]
    # 보이는 담은 낮게, 넘지 못하게 하는 벽은 투명하게: 출발점에서 끝 구역까지 보입니다
    f["WallA"]=P([lw,4,3],[-75+lw/2,2,z0],wall);f["WallB"]=P([rw,4,3],[75-rw/2,2,z0],wall)
    f["BarrierA"]=P([lw,38,1],[-75+lw/2,19,z0],wall,Transparency=1,CastShadow=False);f["BarrierB"]=P([rw,38,1],[75-rw/2,19,z0],wall,Transparency=1,CastShadow=False)
    f["PostA"]=P([2,15,3],[x-8,7.5,z0],trim);f["PostB"]=P([2,15,3],[x+8,7.5,z0],trim)
    checker(f,z0,120,col,mat);sides(f,z0,120,wall,trim)
    f["Lintel"]=P([18,3,3],[x,16.5,z0],trim,attrs={"Label":f"{i+1}구역 · {name}","LabelHeight":6,"LabelSize":4})
    gates[f"Gate{i+1}"]=P([14,13,0.6],[x,6.5,z0],(89,196,141),"ForceField" if False else "SmoothPlastic",attrs={"Need":need[i]},Transparency=0.7,CanCollide=False)
    f["Den"]=P([18,1,18],[0,0.5,z0-104],wall,attrs=None)
    for j,nx in enumerate((-42,0,42)):
        f[f"Nest{j+1}"]=P([13,1.4,13],[nx,0.7,z0-(84 if nx else 78)],(201,138,85),"Wood")
    # 숨거나 돌아갈 장식
    for j,(dx,dz) in enumerate(((-55,-35),(55,-45),(-20,-50),(48,-22),(-48,-62))):
        h=6+j*2
        n=f"Deco{j+1}"
        if i==0: # 둥근 나무
            f[n]=P([2,h,2],[dx,h/2,z0+dz],(150,100,60),"Wood");f[n+"Top"]=P([9,7,9],[dx,h+3,z0+dz],(90,185,80),"Grass")
        elif i==1: # 녹은 버터 계단
            for k in range(3): f[n+"abc"[k]]=P([12-k*4,h/3,12-k*4],[dx,h/6+k*h/3,z0+dz],(255,228-k*14,92))
        elif i==2: # 얼음 기둥
            for k,(a,b) in enumerate(((0,-14),(40,12),(80,4))): f[n+"abc"[k]]=R([3,h*(1.7-k*.35),3],[dx+(k-1)*3,h*.7,z0+dz],(170,230,255),a,b,"Ice")
        else: # 떠 있는 별 바위
            f[n]=R([9,6,9],[dx,14+j*3,z0+dz],(95,75,165),j*30,14,"Slate",CanCollide=False);f[n+"Star"]=R([3,3,3],[dx,20+j*3,z0+dz],(255,240,120),45,45,"Neon",CanCollide=False)
    W[f"Zone{i+1}"]=f
f=W["Zone4"] # 맨 끝의 큰 별문: 출발점에서 보이는 최종 목표
for k in range(9):
    import math
    a=math.pi*k/8;f[f"Arch{k+1}"]=R([11,5,4],[math.cos(a)*34,6+math.sin(a)*38,-474],[(255,120,150),(255,190,90),(255,240,120),(130,230,150),(120,200,255)][k%5],0,math.degrees(a)+90,"Neon")
W["Gates"]=gates
plots={"$className":"Folder"}
pc=[(255,134,171),(140,205,240),(170,220,130),(255,190,110),(190,160,235),(130,220,200)]
for i in range(6):
    side=-1 if i%2==0 else 1;z=35+44*(i//2);cx=side*48
    p={"$className":"Folder","$attributes":{"Owner":{"Float64":0},"OwnerName":{"String":""},"Income":{"Float64":0}}}
    p["Base"]=P([44,1,38],[cx,0.5,z],pc[i])
    p["Back"]=P([1.5,12,38],[side*69.5,7,z],pc[i])
    p["Sign"]=P([1,3,20],[side*68,12,z],(255,248,227))
    p["Front"]=P([1,0.2,20],[side*22,0.2,z],pc[i],Transparency=1,CanCollide=False)
    for k in range(12):
        row,colm=divmod(k,4)
        p[f"Slot{k+1}"]=P([5,2+(row)*1.6,5],[side*(36+row*12),1+(2+row*1.6)/2,z-13.5+colm*9],(255,248,227))
    plots[f"Plot{i+1}"]=p
W["Plots"]=plots
F=lambda v:{"Float64":v}
cfg={"RestLength":8,"RestRadius":2.6,"SlipGrace":0.15,"BaseSpeed":22,"SpeedPerLevel":1.2,"MaxLevel":25,"ClumpSpeed":0.62,"TugForce":55,"SnapKick":32,"MonsterSpeed":1,"MonsterWake":0.8,"MonsterReach":6,"NestRespawn":6,"AiWait":4}
L=lambda f:{"$path":"src/"+f}
proj={"name":"MallangiStage2","tree":{"$className":"DataModel",
"ReplicatedStorage":{"$className":"ReplicatedStorage","Shared":{"$className":"Folder","Catalog":L("shared/Catalog.luau"),"Rules":L("shared/Rules.luau"),"Looks":L("shared/Looks.luau"),"MallangiConfig":{"$className":"Configuration","$attributes":{**{k:F(v) for k,v in cfg.items()},"CurrencyName":{"String":"코인"}}}}},
"ServerScriptService":{"$className":"ServerScriptService","Mallangi":{"$className":"Folder","Main":L("server/Main.server.luau"),"Carry":L("server/Carry.luau"),"Monsters":L("server/Monsters.luau"),"Shop":L("server/Shop.luau")}},
"StarterPlayer":{"$className":"StarterPlayer","$properties":{"CharacterWalkSpeed":22},"StarterPlayerScripts":{"$className":"StarterPlayerScripts","Visuals":L("client/Visuals.client.luau"),"Hud":L("client/Hud.client.luau")}},
"Lighting":{"$className":"Lighting","$properties":{"Ambient":[0.55,0.52,0.55],"OutdoorAmbient":[0.62,0.6,0.62],"Brightness":2,"ClockTime":13.5}},
"Workspace":{"$className":"Workspace","$properties":{"StreamingEnabled":False},"World":W}}}
json.dump(proj,open("default.project.json","w"),ensure_ascii=False,indent=1)
