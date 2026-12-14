// Independent arithmetic: no tuning to reproduce the screenshot's 3.4%.
const fs=require('node:fs');
const path=require('node:path');
const assert=require('node:assert/strict');
const rapier={min:34,max:63,speed:1.7,agility:8};
const hammer={min:46,max:86,speed:1.6,agility:0};
const dps=x=>(x.min+x.max)/(2*x.speed);
const chain=125*(1+.7+.7**2);
const physical=ap=>({attackPower:ap,before:dps(rapier)+ap/14,after:dps(hammer)+ap/14,
 gainPercent:100*((dps(hammer)+ap/14)/(dps(rapier)+ap/14)-1)});
const proc=({nominalPPM=.9,landed=.745,spellLand=.86,spellCrit=.06,fury=true,strikeInterval=6}={})=>{
  const chance=nominalPPM*hammer.speed/60;
  const autoHits=landed/hammer.speed;
  const eligible=autoHits*(fury?2:1)+(strikeInterval>0?landed/strikeInterval:0);
  const perSecond=eligible*chance;
  return {assumptions:{nominalPPM,landed,spellLand,spellCrit,fury,strikeInterval,haste:0,natureResistance:0},
    procsPerMinute:60*perSecond,
    singleTargetDPS:perSecond*125*spellLand*(1+.5*spellCrit),
    threeTargetDPS:perSecond*chain*spellLand*(1+.5*spellCrit)};
};
const result={
 scope:'Displayed-item arithmetic and declared reference scenarios, not a live player snapshot or a new addon verdict.',
 raw:{before:dps(rapier),after:dps(hammer),gainPercent:100*(dps(hammer)/dps(rapier)-1),
   damagePerSwingGainPercent:100*((hammer.min+hammer.max)/(rapier.min+rapier.max)-1),
   swingFrequencyGainPercent:100*(rapier.speed/hammer.speed-1)},
 attackPowerScenarios:[0,200,400,600].map(physical),
 proc:{nominalPPM:.9,chancePerEligibleHit:.9*hammer.speed/60,meanFirstHit:125,meanThreeHits:chain,
   confidence:'Pinned merged evidence uses 0.9 PPM, observed. Dec 14 draft PR #1573 proposes 1.0 PPM, still observed. Both are scenarios, not a Blizzard guarantee. No three full-damage bounces assumed.',
   whiteOnlyNoMissNoCrit:proc({landed:1,spellLand:1,spellCrit:0,fury:false,strikeInterval:0}),
   illustrativePaladin:proc(),
   draftRecountSensitivity:proc({nominalPPM:1})},
 oldScoreInterpretation:{displayedBalancedPercent:3.4,survivalShare:.60,threatShare:.30,manaShare:.10,
   threatGainIfSurvivalAndManaUnchanged:100*(1.034**(1/.3)-1)},
 sources:['https://www.wowhead.com/forever/item=12794','https://www.wowhead.com/forever/item=7944',
 'https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/docs/evidence/EV-0184-masterwork-stormhammer-proc-rate-and-its-chain-lightning.md',
 'https://github.com/wowsims/forever/pull/1573']
};
assert.ok(Math.abs(result.raw.gainPercent-44.587628865979376)<1e-10);
assert.ok(Math.abs(result.proc.chancePerEligibleHit-.024)<1e-10);
assert.equal(chain,273.75);
assert.ok(Math.abs(result.proc.whiteOnlyNoMissNoCrit.singleTargetDPS-1.875)<1e-10);
assert.ok(result.attackPowerScenarios.every((x,i,a)=>i===0||x.gainPercent<a[i-1].gainPercent));
assert.ok(result.proc.illustrativePaladin.threeTargetDPS<3*result.proc.illustrativePaladin.singleTargetDPS);
assert.ok(Math.abs(result.proc.draftRecountSensitivity.singleTargetDPS/result.proc.illustrativePaladin.singleTargetDPS-1/.9)<1e-10);
fs.writeFileSync(path.join(__dirname,'../research/stormhammer-arithmetic.json'),JSON.stringify(result,null,2)+'\n');
console.log(JSON.stringify(result,null,2));
