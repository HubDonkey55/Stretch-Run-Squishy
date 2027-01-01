async function run() {
  const hud=await figma.getNodeByIdAsync("5:108");
  if (!hud || !hud.children || !hud.children.some(n=>n.name==="IndexButton")) {
    figma.closePlugin("원본 파일의 최고 단계 프레임 5:108을 확인해 주세요.");
    return;
  }
  figma.showUI(__html__,{width:340,height:392});
  figma.ui.onmessage=()=>figma.closePlugin();
  const tmp=hud.clone();
  try {
    const stats=tmp.children.find(n=>n.name==="Stats");
    const fill=stats.findOne(n=>n.name==="LevelFill");
    const face=stats.findOne(n=>n.name==="Runner");
    async function send(n,name) {
      const bytes=await n.exportAsync({format:"PNG",constraint:{type:"SCALE",value:3}});
      figma.ui.postMessage({file:name+".png",data:bytes});
    }
    for (const key of ["ShopButton","IndexButton"]) {
      const button=tmp.children.find(n=>n.name===key);
      const badge=button.findOne(n=>n.name==="Badge");
      if(badge)badge.visible=false;
      await send(button,key);
    }
    await send(face,"Runner");
    await send(fill,"LevelFill");
    face.visible=false;fill.visible=false;
    for (const n of stats.children) if(n.type==="TEXT" && n.characters!=="속도") n.visible=false;
    await send(stats,"StatsBase");
    figma.ui.postMessage({status:"완료 · 파일별로 클릭해 저장하세요."});
  } finally {tmp.remove();}
}
run().catch(e=>figma.closePlugin(String(e)));

