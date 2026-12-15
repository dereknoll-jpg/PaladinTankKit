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
function scenario(className, legacyQueue = false, inCombatAtLoad = false) {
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
  for (const file of files.filter(x => x.endsWith('.lua'))) {
    const source = fs.readFileSync(path.join(dir, file), 'utf8');
    parse(source, { luaVersion: '5.1' });
    run(`assert(load(${JSON.stringify(source)}, ${JSON.stringify(file)}))('PaladinTankKit', TEST_NS)`, file);
  }
  if (inCombatAtLoad) run("COMBAT = true", "Enter combat before addon initialization");
  run("TEST_NS.events.scripts.OnEvent(TEST_NS.events, 'ADDON_LOADED', 'PaladinTankKit')", 'Addon load');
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
for (const [file, w, h] of [['Halo',64,64], ['Trail',128,8], ['Sweep',32,32],
  ['IconFace',64,64], ['IconRim',64,64], ['MetalRim',64,64], ['MetalInset',64,64], ['IconLight',64,64], ['IconShade',64,64], ['IconGlow',64,64], ['Rail',256,4]]) {
  const b = fs.readFileSync(path.join(dir, 'Media', `${file}.tga`));
  assert.equal(b[2], 2); assert.equal(b[16], 32); assert.equal(b[17], 0x28);
  assert.equal(b.readUInt16LE(12), w); assert.equal(b.readUInt16LE(14), h);
  assert.equal(b.length, 18 + w*h*4);
  const alpha = Array.from({length:w*h}, (_,i) => b[21+i*4]);
  assert.ok(Math.max(...alpha) > 120 && Math.min(...alpha) === 0, `${file} has a visible smooth alpha range`);
}
const other = scenario('WARRIOR', false);
const rescueTexture=fs.readFileSync(path.join(dir,'Media','RescueIcon.tga'));
assert.equal(rescueTexture.readUInt16LE(12),64);assert.equal(rescueTexture.readUInt16LE(14),64);
assert.equal(rescueTexture[2],2);assert.equal(rescueTexture[16],32);assert.equal(rescueTexture.length,18+64*64*4);
other(`assert(TEST_NS.frame == nil); assert(TEST_NS.events.scripts.OnUpdate == nil)
  PaladinTankKit_Mark(8); assert(#MARKS == 0)
  SlashCmdList.PALADINTANKKIT('preview'); assert(TEST_NS.frame == nil)`, 'Non-Paladin isolation');
console.log('PASS: Lua 5.1 syntax, TOC/bindings, Paladin initialization and non-Paladin isolation.');
