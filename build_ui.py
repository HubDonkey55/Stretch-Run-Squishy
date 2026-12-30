# UI의 기본 틀(회색). 꾸미기는 스튜디오의 StarterGui > MallangiUI 에서 합니다.
def U(sx,ox,sy,oy): return {"UDim2":[[sx,ox],[sy,oy]]}
G=lambda v:[v,v,v]
def E(cls,pos,size,children=None,**p):
    d={"$className":cls,"$properties":{"Position":pos,"Size":size,"BorderSizePixel":1 if cls!="TextLabel" else 0,**p}}
    d.update(children or {});return d
def T(cls,pos,size,text,ts=18,children=None,**p):
    base={"Text":text,"TextSize":ts,"TextColor3":G(0.1),"FontFace":{"Font":{"family":"rbxasset://fonts/families/GothamSSm.json","weight":"Bold","style":"Normal"}}}
    if cls=="TextLabel": base["BackgroundTransparency"]=1
    else: base["BackgroundColor3"]=G(0.62)
    base.update(p);return E(cls,pos,size,children,**base)
W={"TextColor3":G(1),"TextStrokeTransparency":0,"TextStrokeColor3":G(0)}
mid={"AnchorPoint":[0.5,0.5],"BackgroundColor3":G(0.72),"Visible":False,"ZIndex":5}
def limit(x,y): return {"$className":"UISizeConstraint","$properties":{"MaxSize":[x,y]}}
def row(order,name,detail,buttons):
    c={"Title":T("TextLabel",U(0,12,0,8),U(0.55,0,0,24),name,18,TextXAlignment="Left"),"Detail":T("TextLabel",U(0,12,0,36),U(0.55,0,0,30),detail,14,TextXAlignment="Left",TextWrapped=True)}
    if buttons:
        c["BuyOne"]=T("TextButton",U(1,-176,0,10),U(0,80,0,56),"+1",16);c["BuyMax"]=T("TextButton",U(1,-88,0,10),U(0,80,0,56),"최대",16)
    return E("Frame",U(0,0,0,0),U(1,-8,0,76),c,BackgroundColor3=G(0.8),LayoutOrder=order)
def ui():
    speed=row(1,"속도 올리기","",True)
    shop={"SizeLimit":limit(560,420),"Title":T("TextLabel",U(0,16,0,8),U(0.4,0,0,40),"상점",24,TextXAlignment="Left"),
      "Coins":T("TextLabel",U(0.4,0,0,8),U(0.6,-72,0,40),"0",20,TextXAlignment="Right"),
      "Close":T("TextButton",U(1,-52,0,8),U(0,44,0,44),"X",20),
      "List":E("ScrollingFrame",U(0,12,0,60),U(1,-24,1,-72),{"Layout":{"$className":"UIListLayout","$properties":{"SortOrder":"LayoutOrder","Padding":{"UDim":[0,8]}}},
        "Speed":speed,"Slot2":row(2,"빈 칸 (준비 중)","새 상품 자리",False),"Slot3":row(3,"빈 칸 (준비 중)","새 상품 자리",False)},
        BackgroundTransparency=1,ScrollBarThickness=6,CanvasSize=U(0,0,0,0),AutomaticCanvasSize="Y")}
    cell=E("Frame",U(0,0,0,0),U(0,120,0,150),{"Picture":E("ViewportFrame",U(0.5,0,0,8),U(0,76,0,54),{"Mark":T("TextLabel",U(0,0,0,0),U(1,0,1,0),"?",30,TextColor3=G(1))},AnchorPoint=[0.5,0],BackgroundColor3=G(0.5)),
      "Title":T("TextLabel",U(0,2,0,64),U(1,-4,0,22),"이름",14,TextScaled=False),"Rarity":T("TextLabel",U(0,2,0,86),U(1,-4,0,18),"등급",13,TextStrokeTransparency=0.4,TextStrokeColor3=G(0)),
      "Detail":T("TextLabel",U(0,2,0,104),U(1,-4,0,40),"설명",13,TextWrapped=True)},BackgroundColor3=G(0.8),Visible=False)
    index={"SizeLimit":limit(620,480),"Title":T("TextLabel",U(0,16,0,8),U(1,-80,0,40),"말랑이 도감",24,TextXAlignment="Left"),"Close":T("TextButton",U(1,-52,0,8),U(0,44,0,44),"X",20),
      "List":E("ScrollingFrame",U(0,12,0,60),U(1,-24,1,-72),{"Layout":{"$className":"UIGridLayout","$properties":{"SortOrder":"LayoutOrder","CellSize":U(0.25,-8,0,150),"CellPadding":U(0,8,0,8)}}},
        BackgroundTransparency=1,ScrollBarThickness=6,CanvasSize=U(0,0,0,0),AutomaticCanvasSize="Y"),"Template":cell}
    hud={"ShopButton":T("TextButton",U(0,16,0.4,0),U(0,150,0,52),"상점",20),
      "IndexButton":T("TextButton",U(0,16,0.4,62),U(0,150,0,52),"도감",20,{"Badge":T("TextLabel",U(1,-14,0,-12),U(0,28,0,28),"1",15,BackgroundTransparency=0,BackgroundColor3=[0.85,0.2,0.2],TextColor3=G(1),Visible=False)}),
      "Stats":E("Frame",U(0,16,1,-122),U(0,300,0,106),{"Speed":T("TextLabel",U(0,0,0,0),U(1,0,0,34),"속도",26,TextXAlignment="Left",**W),"Coins":T("TextLabel",U(0,0,0,34),U(1,0,0,42),"0",34,TextXAlignment="Left",**W),"PerSecond":T("TextLabel",U(0,0,0,78),U(1,0,0,24),"초당",18,TextXAlignment="Left",**W)},BackgroundTransparency=1)}
    seg=lambda c,z=1,**p:E("Frame",U(0,0,0,0),U(0,0,1,0),BackgroundColor3=c,ZIndex=z,**p)
    return {"$className":"ScreenGui","$properties":{"ResetOnSpawn":False,"ZIndexBehavior":"Sibling"},
      "Hud":E("Frame",U(0,0,0,0),U(1,0,1,0),hud,BackgroundTransparency=1),
      "StretchBar":E("Frame",U(0.5,0,0,14),U(0.5,0,0,22),{"SizeLimit":limit(420,22),"Good":seg([0.4,0.75,0.5]),"Danger":seg([0.9,0.3,0.25]),"Needle":E("Frame",U(0,0,0.5,0),U(0,8,1.5,0),AnchorPoint=[0.5,0.5],BackgroundColor3=G(0.1),ZIndex=3)},AnchorPoint=[0.5,0],BackgroundColor3=G(0.9),Visible=False),
      "Status":T("TextLabel",U(0.05,0,0,44),U(0.9,0,0,28),"",20,**W),"Toast":T("TextLabel",U(0.05,0,0.22,0),U(0.9,0,0,70),"",28,**W),
      "Version":T("TextLabel",U(1,-60,1,-22),U(0,52,0,18),"v5",12,TextXAlignment="Right",**W),
      "Reward":E("Frame",U(0.5,0,0.42,0),U(0,420,0,420),{
        "Ray":E("Frame",U(0.5,0,0.4,0),U(0,34,0,520),{"Fade":{"$className":"UIGradient","$properties":{"Rotation":90,"Transparency":{"NumberSequence":{"keypoints":[{"time":0,"value":1,"envelope":0},{"time":0.5,"value":0.1,"envelope":0},{"time":1,"value":1,"envelope":0}]}}}}},AnchorPoint=[0.5,0.5],BackgroundColor3=G(1),Visible=False,ZIndex=1),
        "Glow":E("Frame",U(0.5,0,0.4,0),U(0,260,0,260),{"Round":{"$className":"UICorner","$properties":{"CornerRadius":{"UDim":[1,0]}}}},AnchorPoint=[0.5,0.5],BackgroundColor3=G(1),BackgroundTransparency=0.5,ZIndex=2),
        "Picture":E("ViewportFrame",U(0.5,0,0.4,0),U(0,200,0,200),AnchorPoint=[0.5,0.5],BackgroundTransparency=1,ZIndex=3),
        "Rarity":T("TextLabel",U(0,0,0.66,0),U(1,0,0,30),"등급",24,ZIndex=4,**W),"Title":T("TextLabel",U(0,0,0.66,30),U(1,0,0,40),"이름",32,ZIndex=4,**W),
        "Detail":T("TextLabel",U(0,0,0.66,72),U(1,0,0,52),"설명",20,ZIndex=4,**W)},AnchorPoint=[0.5,0.5],BackgroundTransparency=1,Visible=False,ZIndex=8),
      "ShopPanel":E("Frame",U(0.5,0,0.5,0),U(0.9,0,0.8,0),shop,**mid),"IndexPanel":E("Frame",U(0.5,0,0.5,0),U(0.9,0,0.8,0),index,**mid)}
