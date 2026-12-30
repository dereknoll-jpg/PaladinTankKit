const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');
const parse = require('luaparse').parse;
const root = path.resolve(__dirname, '..');
const dir = path.join(root, 'PaladinTankKit');
const toc = fs.readFileSync(path.join(dir, 'PaladinTankKit.toc'), 'utf8');
require('../scripts/audit-raid-entry.cjs');
const files = toc.split(/\r?\n/).map(x => x.trim()).filter(x => x && !x.startsWith('#'));
assert.match(toc, /## Interface: 16001/);
for (const file of files) assert.ok(fs.existsSync(path.join(dir, file)), `Missing TOC file: ${file}`);
const xml = fs.readFileSync(path.join(dir, 'Bindings.xml'), 'utf8');
assert.match(xml, /name="CLICK PaladinTankKitSkull:Mark"/);
assert.match(xml, /name="CLICK PaladinTankKitCross:Mark"/);
assert.ok(!xml.includes('PaladinTankKit_Mark(') && !xml.includes('PaladinTankKit_Pull('));
function scenario(className, legacyQueue = false, inCombatAtLoad = false, beforeLoad = '', enterWorld = true) {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  function run(source, name) {
    if (lauxlib.luaL_loadbuffer(L, to_luastring(source), null, to_luastring(name)) !== lua.LUA_OK ||
        lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) {
      throw new Error(`${name}: ${to_jsstring(lua.lua_tostring(L, -1))}`);
    }
  }
  run(fs.readFileSync(path.join(__dirname, 'wow-mock.lua'), 'utf8'), 'WoW mock');
  run(`CLASS = ${JSON.stringify(className)}`, 'Class selection');
  run('PaladinTankKitDB = { enabled = true }', 'Existing-profile fixture');
  for (const file of files.filter(x => x.endsWith('.lua'))) {
    const source = fs.readFileSync(path.join(dir, file), 'utf8');
    parse(source, { luaVersion: '5.1' });
    run(`assert(load(${JSON.stringify(source)}, ${JSON.stringify(file)}))('PaladinTankKit', TEST_NS)`, file);
  }
  if (inCombatAtLoad) run("COMBAT = true", "Enter combat before addon initialization");
  if (beforeLoad) run(beforeLoad, 'Unit frame integration setup');
  run("TEST_NS.events.scripts.OnEvent(TEST_NS.events, 'ADDON_LOADED', 'PaladinTankKit')", 'Addon load');
  if (enterWorld && !inCombatAtLoad && className === 'PALADIN') {
    run("TEST_NS.events.scripts.OnEvent(TEST_NS.events, 'PLAYER_ENTERING_WORLD', true, false)", 'First world entry');
  }
  // Retain regression coverage for the old queue, which production no longer uses.
  if (legacyQueue) run('TEST_NS.assistedMarking=false', 'Legacy queue fixture');
  return run;
}
if(process.argv.includes('--gear')){
  for(const file of ['gear-character','gear-rotation','gear-availability']){
    const filePath=path.join(__dirname,file+'.lua');
    if(fs.existsSync(filePath)){
      const check=scenario('PALADIN');
      if(file==='gear-rotation')check(fs.readFileSync(path.join(__dirname,'fixtures/gear-items.lua'),'utf8'),'Real gear fixtures');
      check(fs.readFileSync(filePath,'utf8'),file);
    }
  }
  console.log('PASS: focused gear checks.');process.exit(0);
}
const deferred = scenario('PALADIN', false, true);
deferred(fs.readFileSync(path.join(__dirname, 'review-events.lua'), 'utf8'), 'Combat initialization, secure controls and cast filtering');
const unitFrames = fs.readFileSync(path.join(__dirname, 'unit-frames.lua'), 'utf8');
scenario('PALADIN')(unitFrames, 'Unit frames with ClickCastFrames available for late Clique');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'layout-controls.lua'), 'utf8'), 'Unit frame preview toolbar');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'action-bar-artwork.lua'), 'utf8'), 'Native action and aura bar artwork');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'custom-action-bars.lua'), 'utf8'), 'Custom action bar layouts');
scenario('PALADIN', false, false, 'PaladinTankKitDB=nil')(fs.readFileSync(path.join(__dirname, 'settings-transfer.lua'), 'utf8'), 'Fresh defaults and settings transfer');
const cliqueFirst = scenario('PALADIN', false, true, `
  FIRST_CLIQUE = {}
  ClickCastFrames = setmetatable({}, {__newindex = function(_, frame, enabled)
    assert(not InCombatLockdown(), "Unit frame compatibility registration should wait out combat")
    FIRST_CLIQUE[frame] = enabled
  end})
`);
cliqueFirst(`
  assert(TEST_NS.unitFrameEvents == nil and TEST_NS.unitFrames == nil,
      "Unit frames wait for protected startup")
  COMBAT = false
  TEST_NS.events.scripts.OnEvent(TEST_NS.events, 'PLAYER_REGEN_ENABLED')
`, 'Clique loaded before unit frames with deferred combat startup');
cliqueFirst(unitFrames, 'Unit frames with Clique intercepting registrations');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'blizzard-frames.lua'), 'utf8'), 'Native unit frame replacement');
for (const reload of [false, true]) {
  const savedLayout = scenario('PALADIN', false, false, `
    PaladinTankKitDB = {locked=true, unitFramePlayer=true, unitFrameTarget=true,
      unitFrameTargetTarget=true, unitFrameParty=true, unitFrameHealthText='both', unitFrameDebuffs='cleanse',
      unitFrameTargetCast=false, unitFrameTargetTargetCast=false, unitFrameCastDefaultsMigrated=${reload},
      unitFramePlayerCast=${reload ? 'false' : 'nil'}, unitFrameArtwork=${reload ? 'false' : 'nil'},
      unitFrameBuffs='world', unitFrameAuraLimit=5, unitFrameAuraRowsMigrated=${reload},
      unitFramePartyBuffs=${reload ? "'flask'" : 'nil'}, unitFramePartyPosition={x=-88,y=144,space='UIParent'},
      unitFrameRaidBuffs=${reload},
      unitFrameRaidDebuffs=${reload ? "'all'" : 'nil'},
      unitFrameRaid=true, unitFrameRaidLayout='40', unitFrameRaidScale20=.72, unitFrameRaidScale40=.87,
      unitFrameRaidPositions={['20']={anchor={x=-130,y=180},raid1={x=-75,y=225,scale=.99}},
        ['40']={anchor={x=165,y=205},raid1={x=220,y=260,scale=.99}}}}
    RAID, GROUP = true, true
    UIParent:SetSize(1920,1440)
    PlayerFrame = CreateFrame('Button', 'PlayerFrame', UIParent)
    TargetFrame = CreateFrame('Button', 'TargetFrame', UIParent)
    TargetFrameToT = CreateFrame('Button', 'TargetFrameToT', TargetFrame)
    PartyFrame = CreateFrame('Frame', 'PartyFrame', UIParent)
    CompactRaidFrameContainer = CreateFrame('Frame', 'CompactRaidFrameContainer', UIParent)
    local create = CreateFrame
    function CreateFrame(kind,name,parent,template)
      if template and template:find('SecureUnitButtonTemplate',1,true) then
        assert(WORLD_READY, 'Secure unit frames must wait until the world is ready')
      end
      return create(kind,name,parent,template)
    end
  `, false);
  savedLayout(`
    local p=TEST_NS
    assert(p.db.unitFramePlayer and p.db.locked and not p.anchorLabel:IsShown(), 'Saved HUD lock is applied on addon load')
    assert(p.db.unitFrameCastDefaultsMigrated and p.db.unitFramePlayerCast==${!reload}
      and p.db.unitFrameTargetCast==${!reload} and p.db.unitFrameTargetTargetCast==${!reload}
      and p.db.unitFrameArtwork==${!reload}, 'Legacy cast preferences upgrade once and saved cast/artwork opt-outs survive reload')
    assert(not p.unitFrames and PlayerFrame:IsVisible(), 'Native frame remains while waiting for the world')
    WORLD_READY=true
    p.events.scripts.OnEvent(p.events,'PLAYER_ENTERING_WORLD',${!reload},${reload})
    assert(p.unitFrames.player.liveConfigured and ClickCastFrames[p.unitFrames.player], 'Saved player replacement restores itself')
    assert(p.unitFrames.target.liveConfigured and p.unitFrames.targettarget.liveConfigured
      and p.unitFrames.party4.liveConfigured, 'Saved target and party replacements also restore')
    assert(not PlayerFrame:IsVisible() and not TargetFrame:IsVisible() and not PartyFrame:IsVisible(),
      'Blizzard frames are suppressed after the replacements are configured')
    local raid=p.unitFrameRaidHandle
    assert(p.unitFrames.raid40.liveConfigured and p.liveRaidLayout=='40' and not raid:IsShown()
      and not CompactRaidFrameContainer:IsVisible(), 'Saved raid layout restores without the locked movement handle')
    local function near(a,b) return math.abs(a-b)<.001 end
    local card=p.unitFrames.raid1
    assert(near(raid.point[4]*raid:GetScale(),165) and near(raid.point[5]*raid:GetScale(),205)
      and near(raid:GetScale(),.87) and near(card:GetScale(),.87)
      and near(card.point[4]*card:GetScale(),220) and near(card.point[5]*card:GetScale(),260),
      'Saved forty-player scale and detached card position restore on startup')
    p.db.unitFrameRaidLayout='20'
    p:RefreshUnitFrames()
    assert(near(raid.point[4]*raid:GetScale(),-130) and near(raid.point[5]*raid:GetScale(),180)
      and near(raid:GetScale(),.72) and near(card:GetScale(),.72)
      and near(card.point[4]*card:GetScale(),-75) and near(card.point[5]*card:GetScale(),225),
      'Saved twenty-player scale and detached card position remain independent across startup')
    assert(not p.anchorLabel:IsShown() and p.db.unitFrameHealthText=='both', 'Saved lock and text options are preserved')
    assert(p.db.unitFrameRaidDebuffs==${reload ? "'all'" : "'cleanse'"} and p.db.unitFrameDebuffs=='cleanse',
      'Raid debuff settings migrate once and retain an explicit independent value')
    assert(p.db.unitFrameRaidBuffs==${reload ? "'all'" : "'off'"},
      'Saved Raid buff booleans migrate to their equivalent menu modes')
    assert(p.db.unitFramePartyBuffs==${reload ? "'flask'" : "'world'"}
      and p.db.unitFrameTargetBuffs=='world' and p.db.unitFrameTargetTargetDebuffs=='cleanse'
      and p.db.unitFrameAuraLimit==${reload ? 5 : 15},
      'Independent aura modes and the one-time former default limit migration survive startup')
    assert(p.db.unitFramePartyGrouped and p.unitFrames.party1.partyGroupX==-88
      and p.unitFrames.party1.partyGroupY==144 and p.unitFrames.party4.partyGroupX==-88,
      'The grouped Party center restores independently across startup')
  `, reload ? 'Saved layout on UI reload' : 'Saved layout on login');
}
const lateLayout=scenario('PALADIN',false,false,`
  PaladinTankKitDB={locked=true,unitFramePlayer=true,unitFrameParty=true,unitFrameManaRule=true}
  PlayerFrame=CreateFrame('Button','PlayerFrame',UIParent)
  PartyFrame=CreateFrame('Frame','PartyFrame',UIParent)
`,false);
lateLayout(`
  local p=TEST_NS
  local callbacks={}
  C_Timer={After=function(delay,callback) callbacks[#callbacks+1]=callback end}
  p.events.scripts.OnEvent(p.events,'PLAYER_ENTERING_WORLD',false,true)
  assert(not p.unitFrames and #callbacks==1 and p.db==PaladinTankKitDB)
  local create=p.InitializeUnitFrames
  local attempt=0
  p.InitializeUnitFrames=function(self)
    attempt=attempt+1
    if attempt==1 then error('simulated early UI dependency') end
    create(self)
  end
  callbacks[1]()
  assert(not p.unitFrames and #callbacks==2 and PlayerFrame:IsVisible())
  callbacks[2]()
  assert(p.unitFrames.player:IsVisible() and p.unitFrames.party4.liveConfigured)
  assert(not PlayerFrame:IsVisible() and not PartyFrame:IsVisible())
  local lifecycle
  for _,frame in ipairs(FRAMES) do if frame.events.PLAYER_LOGOUT then lifecycle=frame;break end end
  assert(lifecycle and p.db.unitFramePlayer and p.db.unitFrameParty and p.db.locked and p.db.unitFrameManaRule)
  p.draggingHUD=true
  p.unitFrameDrag={frame=p.unitFrames.player,scale=1}
  lifecycle.scripts.OnEvent(lifecycle,'PLAYER_LOGOUT')
  assert(not p.draggingHUD and not p.unitFrameDrag and p.db.position and p.db.unitFramePositions.player)
  assert(p.db==PaladinTankKitDB and p.db.unitFramePlayer and p.db.unitFrameParty and p.db.unitFrameManaRule)
`, 'Late world-entry retry and pre-serialization drag saving');
scenario('PALADIN')(`
  local p=TEST_NS
  local bar=CreateFrame('StatusBar','PlayerCastingBarFrame',UIParent)
  PlayerCastingBarFrame=bar
  bar:SetPoint('CENTER',UIParent,'CENTER',0,-156)
  bar:SetValue(.37)
  local point=bar.point
  bar.UpdateBarFillTexture=function(self,full)
    self:SetStatusBarTexture(self.barType or 'standard')
    self:SetStatusBarColor(1,1,1)
  end
  bar:UpdateBarFillTexture(false)
  p:ToggleSettings()
  p:RefreshPlayerCastBarStyle()
  assert(not p.playerCastBarStyle and bar.statusBarTexture=='standard', 'Player cast bar styling is opt-in')
  local option=p.checks.castBarStyle
  option.scripts.OnClick(option)
  assert(bar.statusBarTexture:find('UnitFrameFill',1,true) and p.playerCastBarStyle.enabled, 'Standard casts receive the TankKit skin')
  bar.barType='interrupted';bar:UpdateBarFillTexture(true)
  assert(bar.statusBarTexture=='interrupted', 'Interrupted casts keep their native fill')
  bar.barType='channel';bar:UpdateBarFillTexture(false)
  assert(bar.statusBarTexture:find('UnitFrameFill',1,true) and bar.point==point and bar.value==.37,
    'A styled channel keeps its position and native progress')
  option.scripts.OnClick(option)
  assert(bar.statusBarTexture=='channel' and not p.playerCastBarStyle.enabled and bar.point==point,
    'Disabling the skin restores the native fill at the same position')
`, 'Opt-in native player cast bar skin');
const activation = fs.readFileSync(path.join(__dirname, 'unit-frame-activation.lua'), 'utf8');
scenario('PALADIN', false, false, '', false)(activation, 'Unit frame settings recover without a world-entry callback');
scenario('PALADIN', false, false, 'COLD_PREVIEW = true', false)(activation, 'Cold solo preview respects real combat');
const raidFrames = fs.readFileSync(path.join(__dirname, 'raid-frames.lua'), 'utf8');
scenario('PALADIN')(raidFrames, 'Raid frame security, layout and solo preview');
scenario('PALADIN', false, false, `
  RAID_CLIQUE_REGISTRATIONS, RAID_CLIQUE_COUNTS = {}, {}
  ClickCastFrames = setmetatable({}, {__newindex = function(_, frame, enabled)
    assert(not InCombatLockdown(), "Raid click-casting registration must wait out combat")
    RAID_CLIQUE_REGISTRATIONS[frame] = enabled
    RAID_CLIQUE_COUNTS[frame] = (RAID_CLIQUE_COUNTS[frame] or 0)+1
  end})
`)(raidFrames, 'Raid frames register once with preloaded Clique');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'unit-frame-casts.lua'), 'utf8'), 'Attached Target and Target-of-target cast bars');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'unit-frame-artwork.lua'), 'utf8'), 'Unit frame artwork and Settings');
if (process.argv.includes('--frames')) process.exit(0);
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'ux-preview.lua'), 'utf8'), 'HUD preview and accessibility');
const run = scenario('PALADIN', true);
const assisted = scenario('PALADIN', false);
assisted(fs.readFileSync(path.join(__dirname, 'assisted-marking.lua'), 'utf8'), 'Secure assisted marking');
const polish = scenario('PALADIN');
polish(fs.readFileSync(path.join(__dirname, 'protection-polish.lua'), 'utf8'), 'Protection polish and scan efficiency');
const combatProtection = scenario('PALADIN');
combatProtection(fs.readFileSync(path.join(__dirname, 'combat-protection.lua'), 'utf8'), 'First-cast combat protection');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'hud-position.lua'), 'utf8'), 'HUD position persistence');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'rescue.lua'), 'utf8'), 'Secure emergency rescue');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'rescue-raid.lua'), 'utf8'), 'Raid rescue guards');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'wardrobe.lua'), 'utf8'), 'BiS wardrobe and shared scans');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'wardrobe-enchants.lua'), 'utf8'), 'Wardrobe enhancements and cap requirements');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname, 'backend-audit.lua'), 'utf8'), 'Backend audit call counts');
const gear = scenario('PALADIN');
gear(fs.readFileSync(path.join(__dirname, 'gear-advice.lua'), 'utf8'), 'Protection gear recommendations');
const bis = scenario('PALADIN');
bis(fs.readFileSync(path.join(__dirname, 'bis-tooltips.lua'), 'utf8'), 'Gold pre-raid BiS highlights');
for (const file of ['gear-profiles','gear-character','farm-list','aura-choice','visual-polish']) {
  scenario('PALADIN')(fs.readFileSync(path.join(__dirname, file+'.lua'), 'utf8'), file);
}
const gearRotation=scenario('PALADIN');
gearRotation(fs.readFileSync(path.join(__dirname,'fixtures/gear-items.lua'),'utf8'),'Real gear fixtures');
gearRotation(fs.readFileSync(path.join(__dirname,'gear-rotation.lua'),'utf8'),'Rotation, procs and outfit scoring');
scenario('PALADIN')(fs.readFileSync(path.join(__dirname,'gear-availability.lua'),'utf8'),'Gear advice availability');
const discovery = scenario('PALADIN');
discovery(fs.readFileSync(path.join(__dirname, 'boss-note-discovery.lua'), 'utf8'), 'Boss note discovery and sharing');
run(fs.readFileSync(path.join(__dirname, 'behavior.lua'), 'utf8'), 'Behavior tests');
const marking = scenario('PALADIN', true);
marking(fs.readFileSync(path.join(__dirname, 'marking.lua'), 'utf8'), 'Dungeon marking and notes');
const motion = scenario('PALADIN', true);
motion(fs.readFileSync(path.join(__dirname, 'motion.lua'), 'utf8'), 'Motion and manual-only safeguards');
const tracking = scenario('PALADIN');
tracking(fs.readFileSync(path.join(__dirname, 'tracking.lua'), 'utf8'), 'Used spell tracking');
const reminders = scenario('PALADIN');
reminders(fs.readFileSync(path.join(__dirname, 'reminders.lua'), 'utf8'), 'Paladin aura reminders');
const defensives = scenario('PALADIN');
defensives(fs.readFileSync(path.join(__dirname, 'defensives.lua'), 'utf8'), 'Defensive timers and equipped shield');
const release = scenario('PALADIN', true);
release(fs.readFileSync(path.join(__dirname, 'release.lua'), 'utf8'), 'Version 1 release safeguards');
const regressions = scenario('PALADIN');
regressions(fs.readFileSync(path.join(__dirname, 'tracking-regressions.lua'), 'utf8'), 'Live tracking regressions');
const combatTracking = scenario('PALADIN');
combatTracking(fs.readFileSync(path.join(__dirname, 'combat-tracking.lua'), 'utf8'), 'Fully hidden combat tracking');
const markingStatus = scenario('PALADIN', true);
markingStatus(fs.readFileSync(path.join(__dirname, 'marking-status.lua'), 'utf8'), 'Marking failure diagnostics');
const timerHiding = scenario('PALADIN');
timerHiding(fs.readFileSync(path.join(__dirname, 'timer-hiding.lua'), 'utf8'), 'Timer hiding and restoration');
const protection = scenario('PALADIN');
protection(fs.readFileSync(path.join(__dirname, 'protection.lua'), 'utf8'), 'Fixed protection and personal cleanse');
const encounterCues = scenario('PALADIN');
encounterCues(fs.readFileSync(path.join(__dirname, 'encounter-cues.lua'), 'utf8'), 'Forever encounter cues');
for (const [file, w, h, transparentEdge = true] of [
  ['Halo', 128, 128], ['Trail', 256, 16], ['Sweep', 128, 128],
  ['IconFace', 128, 128], ['IconRim', 128, 128], ['MetalRim', 128, 128],
  ['MetalInset', 128, 128], ['IconLight', 128, 128], ['IconShade', 128, 128],
  ['IconGlow', 128, 128], ['Rail', 512, 16],
  ['UnitFrameCorner', 64, 64], ['UnitFrameCrest', 64, 64],
  ['UnitArmorChassis', 256, 64], ['UnitArmorClasp', 64, 64], ['UnitRaidTargetEdge', 256, 64],
  ['ActionConsolePlate', 256, 128], ['ActionConsoleContour', 64, 128],
  ['ActionBarEndcap', 256, 256], ['ActionBarSword', 256, 256],
  ['ExperienceTrack', 128, 32], ['ExperienceFill', 128, 32], ['RestedExperienceFill', 128, 32], ['ExperienceBezel', 128, 32],
  ['UnitFrameRail', 256, 16], ['AgedGoldEdge', 256, 16, false],
  ['SettingsBadge', 128, 128], ['SettingsGlaze', 128, 32],
  ['SettingsSwitchTrack', 64, 32], ['SettingsSwitchKnob', 32, 32],
  ['ManaBurnFill', 64, 16, false], ['ManaBurnTip', 64, 32],
  ['RaidRoleTank', 32, 32], ['RaidRoleHealer', 32, 32], ['RaidRoleDamage', 32, 32],
]) {
  const b = fs.readFileSync(path.join(dir, 'Media', `${file}.tga`));
  assert.equal(b[2], 2); assert.equal(b[16], 32); assert.equal(b[17], 0x28);
  assert.equal(b.readUInt16LE(12), w); assert.equal(b.readUInt16LE(14), h);
  assert.equal(b.length, 18 + w*h*4);
  let hasTransparent = false;
  let hasPartialAlpha = false;
  let hasVisible = false;
  for (let i = 21; i < b.length; i += 4) {
    const alpha = b[i];
    hasTransparent ||= alpha === 0;
    hasPartialAlpha ||= alpha > 0 && alpha < (transparentEdge ? 120 : 255);
    hasVisible ||= alpha > 120;
  }
  assert.ok(hasTransparent === transparentEdge && hasPartialAlpha && hasVisible,
    `${file} has its expected smooth alpha range`);
  if (file === 'UnitArmorChassis' || file === 'UnitRaidTargetEdge') {
    const alphaAt = (x, y) => b[21 + (y*w + x)*4];
    // The widest cards meet each shoulder ten pixels into the atlas slice.
    for (let y = 12; y < h - 12; y++) {
      assert.equal(alphaAt(10, y), 255, `${file} seals the left seam`);
      assert.equal(alphaAt(w - 11, y), 255, `${file} seals the right seam`);
    }
    assert.equal(alphaAt(w/2, h/2), 0, `${file} leaves the resources unobscured`);
  }
}
const other = scenario('WARRIOR', false);
for (const [file, size] of [['AddonIcon', 256], ['RescueIcon', 128]]) {
  const brand = fs.readFileSync(path.join(dir, 'Media', `${file}.tga`));
  assert.equal(brand.readUInt16LE(12), size); assert.equal(brand.readUInt16LE(14), size);
  assert.equal(brand[2], 2); assert.equal(brand[16], 32); assert.equal(brand[17], 0x28);
  assert.equal(brand.length, 18 + 4*size*size);
}
other(`assert(TEST_NS.frame == nil); assert(TEST_NS.events.scripts.OnUpdate == nil)
  PaladinTankKit_Mark(8); assert(#MARKS == 0)
  SlashCmdList.PALADINTANKKIT('preview'); assert(TEST_NS.frame == nil)`, 'Non-Paladin isolation');
console.log('PASS: Lua 5.1 syntax, TOC/bindings, Paladin initialization and non-Paladin isolation.');
