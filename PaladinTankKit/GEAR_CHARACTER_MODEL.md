# Player-based gear calculations

Archived 1.2.1 model. The current development implementation is documented in [Gear scoring model](GEAR_SCORING_MODEL.md).

December 13 local update: Consecration now includes expected spell-critical damage. [Raid-entry research and audit](RAID_ENTRY_RESEARCH.md) records three independently assembled plans, acquisition tradeoffs and remaining model limitations. Budget, Hit-capped + AV and All-in replace the four old guide profiles.

Version 1.2.0 audit update, December 11, 2026 for Forever 1.60.1.

Audit corrections: separate melee-only/spell-only critical chance; exclude healing-only crit; include Righteous Fury's additional 1.9 Holy-threat multiplier once the spell is learned, assuming the normal tank buff is used; include Holy Shield's separate 1.2 threat multiplier. RF's global 1.8 threat multiplier cancels between before/after ratios, but its extra Holy component changes Holy-versus-white weighting and cannot be omitted. These changes do not turn the limited reference rotation into a full simulation.

## One verdict

`Protection: Yes - +X% upgrade` or `Protection: No upgrade`. A useful future item adds `at level N`; rings/trinkets can name the replacement slot. No breakdown rows or combat icons are added.

The new default compares the equipped character with that same character after a one-piece swap. Percentages are modeled whole-character goal changes, usually smaller than the previous isolated item-score percentages. They are not exact TPS, DPS or survivability predictions.

For each outcome calculate `after/before`. Combine them as `ratio=survivalRatio^S * threatRatio^T * manaRatio^M`; display `100*(ratio-1)` if positive. Ties and losses say No. Safeguards can veto a positive score.

| Goal | S | T | M | Attackers | Raw physical hit |
| --- | ---: | ---: | ---: | ---: | ---: |
| Balanced | .60 | .30 | .10 | 1 | 18% of original max HP |
| Survival | .85 | .10 | .05 | 1 | 25% of original max HP |
| Dungeon Threat | .30 | .55 | .15 | 3 | 10% of original max HP |

These shares and encounter assumptions are addon design choices, not universal optima. They balance calculated outcomes instead of assigning constant weights to individual stats.

## Native snapshot and replacement

Read max HP/mana, armor, effective primary stats, Defense, avoidance, shield block value, crit, hit, Expertise percentage, haste, main-hand damage/speed and both mana-regeneration regimes outside combat on a tooltip request. Native attribute contributions supply Agility dodge/crit and Intellect crit conversions. Current learned-rank spell descriptions supply baseline damage.

Native totals already include existing gear and talents. Project only the replacement stat differences. Native HP-per-Stamina handles health; Toughness modifies incremental item armor; Agility adds armor and avoidance; Strength adds AP and block value. Divine Strength/Intellect and Kings modify incremental primary stats. Shield Specialization modifies incremental block value, not the already-buffed equipped total. Anticipation and Precision are already reflected in native totals. Sacred Duty receives no obsolete Stamina bonus.

The snapshot is shared for .5 seconds and invalidated by relevant player stat, aura, equipment, level, spell, talent and rating changes. Events invalidate caches without starting character scans. No animation polling or combat stat reads are added. Missing/restricted required data retries quietly without giving a false No or silently reverting to fixed weights. Missing attribute conversions only block swaps that change that attribute.

Short Holy Shield/Redoubt block buffs defer comparisons until they expire. Their current bonuses are not assumed permanent. Long-duration buffs remain part of the native snapshot. Other temporary effects may still influence it; this does not reconstruct a permanent unbuffed character.

## Survival

Reference damage is 80% physical and 20% unreduced magic, with one attack per attacker every two seconds. The enemy offset is the existing 0–3 setting. Blizzard's native armor-effectiveness function evaluates both pieces against the same enemy level, capped at 75% reduction. No retail armor constant is imported.

Defense modifies miss and crit exposure and the replacement's dodge/parry/block chances. Native avoidance is adjusted for enemy level. Outcomes share a capped attack table. Expected physical damage is `(1-miss-dodge-parry+crit)*armoredHit - blockChance*min(blockValue,armoredHit)`. Crits deal double damage. The original HP anchors incoming hit size for both pieces, so additional HP cannot increase the modeled enemy hit. Survival is HP divided by the combined damage fraction.

Blocks require an equipped shield and cannot remove more than the hit. This is average physical mitigation and bulk, not a complete burst/death simulation. Crushing and special boss attacks, healing, spell-block uptime, Fury absorbs, Redoubt uptime, defensive cooldowns and encounter-specific magic schools are excluded.

## Threat

The reference uses actual main-hand damage/speed at 60% physical throughput, learned Consecration damage, Fury on-swing damage and Holy Shield block damage. Incremental AP, weapon DPS and haste change white damage/swing rate. Native spell descriptions anchor current rank damage; incremental SP/Holy damage uses .336 per full Consecration, .10 per Fury swing and .08 per Holy Shield hit. Improved Seals adjusts incremental Fury scaling. Consecration uses the selected goal's target count. Holy damage receives RF's additional 1.9 threat multiplier once learned, assuming normal tank use; Holy Shield also receives its separate 1.2 threat multiplier. The global RF multiplier cancels in the ratio.

Current crit, hit and Expertise affect expected landed damage. Melee miss references for offsets 0–3 are 5/5.5/6/8%; spell references are 4/6/11/17%. Dodge/parry reduction stops contributing when avoidance is exhausted. Holy Shield damage is limited to four blocks per ten seconds without assuming permanent bonus block uptime.

This is a limited throughput proxy, not a complete rotation. Judgements, Holy Strike, Exorcism, proc trinkets, set procs, glancing blows, parry haste and encounter armor differences are excluded. Native displayed spell text must be readable in English. Unknown learned damage text defers the comparison.

## Spirit and mana

Reference budget: `maxMana + 60*(castingRegen+blockManaPerSecond) + 10*normalRegen`. This models a 60-second mana-spending window and 10 seconds of recovery. It excludes drinking, consumables, cast costs, overheal and any claim that every extra point becomes damage.

Forever's Spirit curve is `min(Spirit,50)/4 + max(Spirit-50,0)/8` mana per second. Native Spirit regeneration calibrates modifiers, and swaps use the difference between the before/after curves, including the 50-point breakpoint. Public normal/casting regeneration and known Reverence provide a calibration fallback if the Spirit-only rate is unavailable. The native casting/normal Spirit ratio supplies casting share when available; otherwise Reverence supplies 15/30%. Permanent MP5 adds one mana per second per five MP5 in both regimes. Spirit health regeneration is not counted as combat healing.

Shield Specialization requires the actual talent rank and an equipped shield. Expected mana procs use incoming block rate and 50/100% proc chance. For attempted rate `r`, `r/(1+3*r)` includes the three-second cooldown plus expected waiting time. Each proc restores 4% of projected max mana. Shieldsworn's separate Holy Strike interaction is excluded with the unmodeled rotation.

## Sets, future gear and options

Deathbone Defense/Expertise and Soulforge SP/MP5 breakpoints become actual replacement deltas; native current totals already contain equipped bonuses. Existing proc losses and Soulforge resistance losses are protected without inventing uptime or resistance-school value. Gaining unmodeled bonuses never forces Yes. Set protection is optional.

Future gear faces its earliest equip level while retaining today's actual stats, talents and learned ranks. Future gear/talent points are not invented. Plate unlocks at 40 without receiving a type-based score bonus. Lighter body armor remains opt-in; cloaks/jewelry are exempt. Two-handers, shield removal, permanent class restrictions and level requirements above 60 are not endorsed.

Disable Player-based comparisons to retain the original fixed-weight mode. Its percentages remain item-score percentages. Archived exact-score tests run that evaluator separately; new tests do not enforce screenshot-specific outcomes.

## Research and verification

- [Forever Protection stats](https://www.wowhead.com/forever/guide/classes/paladin/protection/stat-priority-pve-tank): attribute relationships, offensive coefficients and useful hit references. Older Stamina text is superseded by native HP conversion. Approximate offensive stat weights are not used by the new default.
- [Reverence](https://www.wowhead.com/forever/spell=1310899/reverence), [Shield Specialization](https://www.wowhead.com/forever/spell=20150/shield-specialization) and [Sacred Duty](https://www.wowhead.com/forever/spell=1224697/sacred-duty): current effects. The old Shield Specialization spell 20148 is not the current talent record.
- [Forever simulator mana implementation](https://github.com/wowsims/forever/blob/master/sim/core/mana.go): Spirit curve and regeneration regimes. This is a community implementation, not a Blizzard guarantee; native regeneration rates calibrate it.
- [Blizzard player API documentation mirror](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/PlayerScriptDocumentation.lua) and [PaperDoll documentation](https://github.com/Gethe/wow-ui-source/blob/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/PaperDollInfoDocumentation.lua): native signatures, not imported retail game formulas.

Automated checks cover isolated formulas, native snapshot plumbing, shield saturation, talents, Spirit, caps, optional controls, set changes, future gear, broad levels/HP/armor ranges, combat restrictions and the simple tooltip. Live client returned spell text and real item comparisons still need in-game verification.
