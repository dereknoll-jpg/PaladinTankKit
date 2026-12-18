local p,n=TEST_NS,0
local function check(v,message)assert(v,message);n=n+1 end
local function render(dt)NOW=NOW+(dt or .016);p:Render()end
COMBAT=true;p.db.effects=true;p.db.metalSkin=true;p.db.stateAnimations=true
local skullX,skullY=p.skull.point[4],p.skull.point[5]
local crossX,crossY=p.cross.point[4],p.cross.point[5]
p.auras={seal={active=true,expires=NOW+30},forbearance={active=false}}
p.protection={iron={active=true,expires=NOW+6},absorb={active=true,expires=NOW+8,amount=1000,capacity=1000}}
render(.01);render(.15)
check(p.sealTile.rim.texture:find("MetalRim",1,true) and p.sealTile.inset.alpha>0,"Shipped metal textures apply to the real timer renderer")
check(p.statusTiles.iron.rim.texture:find("MetalRim",1,true),"Fixed protection badges share the same material")
check(p.markDock.alpha==1 and p.markBridge.alpha==1,"Skull and X are visually mounted to the rail")
check(p.skull.point[4]==skullX and p.skull.point[5]==skullY and p.cross.point[4]==crossX and p.cross.point[5]==crossY,"Combat styling never moves the secure mark buttons")
check(p.statusTiles.iron.sweep.alpha>0 and p.statusTiles.iron.scale==1,"A new protection application gets an arrival sweep with a fixed click surface")
for i=1,50 do render(.016)end
check(p.statusTiles.iron.sweep.alpha==0 and p.statusTiles.iron.scale==1,"Arrival light settles instead of looping forever")
local railText,badgeText=p.sealTile.count,p.statusTiles.iron.count
check(railText.fontFlags=="OUTLINE" and badgeText.fontFlags=="OUTLINE" and railText.fontFamily==badgeText.fontFamily,
    "Timeline and protection countdowns use the same outlined face")
check(railText.point[1]=="TOP" and badgeText.point[1]=="BOTTOMRIGHT","Outlined labels preserve rail and badge anchors")
local absorb=p.statusTiles.absorb;p.protection.absorb.amount=200;render(.016)
check(absorb.absorbFraction>.2 and absorb.absorbFraction<1 and absorb.absorbEdge:IsShown(),"Readable absorb changes ease towards the new amount")
for i=1,30 do render(.016)end
check(absorb.absorbFraction<.201,"Absorb easing reaches the observed remaining fraction")
local iron=p.statusTiles.iron;p.protection.iron.expires=NOW+1.8;render(.016);render(.16)
check(iron.motion.expiryAt and iron.expiring,"The expiration cue starts once for an observed deadline")
local expiry=iron.motion.expiryAt;for i=1,50 do render(.016)end
check(iron.motion.expiryAt==expiry,"Expiration does not restart its pulse every frame")
p.db.stateAnimations=false;p.protection.absorb.amount=800;render(.016)
check(absorb.absorbFraction==.8 and iron.scale==1 and iron.sweep.alpha==0,"Transitions-off removes interpolation, scaling and sweeps")
p.db.metalSkin=false;render(.016)
check(p.sealTile.rim.texture:find("IconRim",1,true) and p.sealTile.inset.alpha==0 and p.markDock.alpha==0,"Metal styling has an independent reversible switch")
p.db.metalSkin=true;p.db.stateAnimations=true;p.db.reducedMotion=true;render(.016)
check(iron.scale==1 and iron.sweep.alpha==0,"Reduced motion preserves material without decorative travel")
p.db.reducedMotion=false;p.db.effects=false;render(.016)
check(iron.halo.alpha==0 and iron.sweep.alpha==0 and p.sealTile.faceLight.alpha==0,"Effects master disables light and animation")
p.db.effects=true;p.db.showBulwarkActive=false;render(.016)
check(not absorb:IsShown() and not absorb.absorbEdge:IsShown(),"Hiding an active shield also hides its new fill light")
p.db.showIronCreed=true;p.protection.iron={active=true,expires=NOW+6};render(.016)
iron.scripts.OnClick(iron,"MiddleButton")
check(not iron:IsShown() and not p.db.showIronCreed,"Middle-click still hides a polished protection badge immediately")
p:RestoreTimers();render(.016)
check(p.db.showIronCreed and iron:IsShown(),"Existing restore brings back the same fixed badge")
check(#p.timerKeys==5 and #p.statusSpecs==5,"Polish adds zero additional timer tracks or badge types")
check(not p.sealTile.icon.desaturated and not iron.icon.desaturated,"Icons remain fully colored in combat")
print("PASS: "..n.." metal material, state-transition and combat-hiding checks.")
