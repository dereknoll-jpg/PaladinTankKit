# Protection gear calculations

**Default in 1.1.1: [player-based calculations](GEAR_CHARACTER_MODEL.md).** The new model uses character snapshots and before/after outcomes, not the fixed item weights below. Its percentages describe the modeled change for the chosen goal. The remainder of this file documents the archived 1.1.0 evaluator and legacy opt-out, including historical fixture percentages; those are not target results for the new model.

## Archived 1.1.0 fixed-score model

December 5 research and the gold pre-raid BiS catalog are documented in [PROTECTION_RESEARCH.md](PROTECTION_RESEARCH.md). Smart comparisons are now optional and enabled by default. Gold membership is independent of the score and never forces an equip recommendation. All profiles remain declared heuristics, not combat simulation results.

## Smart profiles

Choose Balanced, Survival or Dungeon Threat under `/ptk` → Gear advice. Disabling Smart comparisons restores the original weights below. All profiles preserve shield/weapon and known wearability restrictions. No additional result rows or stat-loss blocks are added to the item tooltip.

**Lighter armor swaps are off by default**, independently of Smart mode and goal. On head, shoulders, chest, waist, legs, feet, wrists and hands, a lower armor class than the equipped piece receives No even if its offensive score is higher. A player may explicitly enable the exception for a deliberate threat outfit. Cloaks and jewelry are excluded from this class policy. It does not automatically reject every same-class loss of armor: those tradeoffs still use the chosen profile.

The screenshot fixtures for Deep-Dweller's Grips (286662) and Oathbound Bracers (274599) both receive No against the pictured mail items. Risen Sentry's Links (287002) resolves its tooltip's fixed +8 Defense without requiring a nonzero rating conversion; at level 35 in Balanced it scores +35.8% against the pictured Crusader's Silvered Chain Leggings. This is a fixture score, not a live-character performance estimate. Partial reads are not cached, allowing later native data to resolve a missing recommendation.

Level 40 permits Plate comparisons; it does not award an arbitrary score bonus to every Plate piece or invalidate already equipped mail. Level requirements affect the equip-level suffix, not the upgrade verdict. Comparisons use the earliest usable level, with both items evaluated at that level. Current native cap totals are omitted for future-level comparisons; future talent points and future equipment are not assumed. Permanent class restrictions, two-handed/shield-removal restrictions and requirements beyond level 60 remain blocked. Heavy Mithril Gauntlet (7919) displays 188 Armor plus 80 bonus Armor: 268 total, versus 149 on Reticulated Bone Gauntlets (9435). The native English tooltip split is reconciled without adding the bonus a second time to an already-inclusive raw total. The screenshot fixture is Yes +22.8% at level 40 even while the wearer is 35 or 39; at 40 the level suffix disappears. A weaker Plate fixture remains No. Conditional set/proc armor is excluded from this permanent-armor fallback.

| Unit | Balanced | Survival | Dungeon Threat |
| --- | ---: | ---: | ---: |
| Stamina | 2 | 3.5 | 1.5 |
| Armor | .05 | .09 | .035 |
| Spell Power / additional Holy damage | 1 | .65 | 1.4 |
| Defense before reference | 1.5 | 3 | 1.1 |
| Defense after reference | .75 | 1.1 | .55 |
| Threat-stat multiplier | 1 | .65 | 1.4 |
| Block chance percentage point | 6 | 9 | 5 |
| Fury weapon-speed coefficient | 12 | 6 | 17 |

The threat multiplier applies to useful hit/expertise, AP, crit, haste and weapon DPS. Smart haste's starting reference is 7 per percentage point, versus the original model's 3. Flat health converts to Stamina-equivalent using native HP-per-Stamina, falling back to the current 15 reference. Below level 20, SP's profile weight is multiplied by .65 to distinguish the pre-Consecration stage. This is a model policy, not a measured coefficient.

Other unchanged unit weights are Agility .7, Strength .5, Intellect .2, dodge/parry 8, and block value .3. Readable Divine Strength and Divine Intellect ranks multiply their respective primary-stat contributions by 1+.02*rank (maximum five). Shieldsworn knowledge adds one to the profile's block weight. Neither change double-counts talent hit/Defense already present in native character totals. English-name talent matching uses the existing talent cache; unidentified ranks add no guessed bonus.

When Fury is learned, a one-handed weapon with readable tooltip speed gains `profile.speed * (1 / speed - 1 / 2)` score, relative to a 2-second reference. This is a deliberately bounded heuristic, not simulated Fury damage or proc uptime. Missing speed is skipped. Weapon damage and speed are separate contributions. Expertise character totals use `GetExpertisePercent` when available; `GetExpertise` skill units are never treated as percentages. Missing totals use baseline marginal weights.

At level 60 the Defense reference is 425/430/435/440 against same-level/+1/+2/+3 targets. Hit references remain as documented below. These references do not guarantee protection against special encounter abilities.

## Verified set handling

Protect set bonuses is independently optional. The outfit is read on demand outside combat and cached until equipment, item-data, level, spell or talent changes. Cosmetic shirts are excluded. A known occupied slot with an unavailable item link makes the comparison retry quietly.

- Deathbone Guardian (native set 124): two-piece +3 Defense and five-piece 2% dodge/parry reduction are valued against the same marginal baseline before/after the swap. Losing the three-piece proc is conservatively blocked while set protection is on.
- Soulforge Armor (native set 1673): two-piece +8 all resistances, three-piece 8 MP5, six-piece +23 SP. The declared utility weights are .3 per all-resistance point (.6 in Survival) and .4 per MP5. Losing the four-piece proc is conservatively blocked while protection is on.

Current item links and native set IDs determine membership; exact known item IDs provide a fallback. Replacing a piece with another from the same family does not remove and re-award its bonus. Static bonuses of affected sets are merged into the old/new item scores, with the old set stats removed from the same character baseline. Percentage uses the resulting old/new scores. Proc gains receive no invented percentage or assumed uptime. Set preservation may intentionally say No for a large raw-stat gain; turn it off to compare only weighted stats.

Sources checked December 5, 2026: [Deathbone](https://www.wowhead.com/forever/item-set=124/deathbone-guardian), [Soulforge](https://www.wowhead.com/forever/item-set=1673/soulforge-armor), [Divine Strength](https://www.wowhead.com/forever/spell=20262/divine-strength), [Divine Intellect](https://www.wowhead.com/forever/spell=20257/divine-intellect).

Other sets, item procs, on-use uptime, temporary raid buffs and encounter-specific resistances are not simulated. No absolute-BiS or percentage-performance claim is made.

The visible result is one line: Protection: Yes - +X% upgrade, or Protection: No upgrade. No separate goal rows, raw-stat list, warning block, model footer or Shift expansion is appended. For rings/trinkets, one beneficial replacement is selected and named on that same line.

## Original balanced weights (Smart comparisons off)

| Stat unit | Score |
| --- | ---: |
| Stamina | 2 |
| Armor | 0.05 |
| Spell Power / additional Holy damage | 1 |
| Strength | 0.5 |
| Agility | 0.7 (includes its armor/avoidance value; no extra armor added again) |
| Intellect | 0.2 |
| Attack Power | 0.25 |
| Crit percentage point | 12 |
| Haste percentage point | 3 |
| Block percentage point | 6 |
| Dodge / parry percentage point | 8 |
| Block value | 0.3 |
| Defense point before/after level-60 440 reference | 1.5 / 0.75 |
| Native exposed weapon DPS | 2 |
| Flat health | 2 / native HP-per-Stamina; 0.2 if unavailable |

These balanced weights are TankKit design choices informed by the Forever Protection guide, rather than an official universal set of gear weights:
https://www.wowhead.com/forever/guide/classes/paladin/protection/stat-priority-pve-tank

That guide's approximate offensive equivalences inform hit/expertise/crit. Melee hit adds 12 and spell hit 9 per useful percentage point, giving unified hit 21 before melee cap and 9 afterward until spell cap. Expertise adds 15 below 6.5%, 7.5 between 6.5% and 14%, and zero afterward. At level 60, current readable hit totals allow same-level/+1/+2/+3 caps of melee 5/5.5/6/8% and spell 4/6/11/17%. Otherwise the declared baseline uses pre-cap weights rather than rejecting ordinary leveling gear. The level-60 Defense reference is not a claim of guaranteed crit immunity.

## Percentage

For each potential replacement, compute both old and new item scores against the same character baseline with the old item subtracted from current hit/expertise/Defense totals. Useful capped stats therefore receive consistent marginal weighting in both scores.

Percent = 100 * (new score - old score) / old score.

A higher score gets Yes and the positive percentage. A tie or lower score gets No with no negative percent. This is an item-score percentage, not a percent increase to character damage, threat or life. A genuinely zero-score old item cannot support a finite percentage; the rare zero-to-positive case says Yes - upgrade without inventing a percent. Missing/secret core stats produce no advisory line and are retried, rather than being falsely reported as No.

Rings/trinkets select the beneficial replacement with greatest absolute weighted gain and identify its slot. Identical equipped links are skipped; alternate variants of an already equipped item compare against their own slot. Two-handed/shield-removal and unmet known wearability requirements are No regardless of score.

## Scope

Static item stats are scored; Smart mode additionally handles the declared speed and set adjustments above. Other effects and personalized rotations are not simulated. Merely having an equip/use spell is not a reason to reject an otherwise readable item. A missing required-level value is normal on quest rewards. Secondary percentages use native item data/explicit English tooltip percentages, or a meaningful native rating-to-bonus ratio; no retail conversion constants are invented. Healing-only power is not Spell Power and aliases are not summed twice.

The chain/leather leg example scores 42.05 versus 33.8 and gives No. The leather-boot screenshot fixture also scores below its equipped boots and gives No. An old score 35 and new score 42 gives Yes +20.0%. These are baseline item judgments, with no claim that 20% item-score gain means 20% more survivability.

Caching, native tooltip callbacks, patch gating and out-of-combat-only stat reads remain. The gear page has independent advice, Smart comparisons, set-protection, lighter-armor and gold-membership switches, plus goal/enemy reference choices. The BiS farm list has its own page and switch, with saved checkmarks and event-driven ownership updates only while that page is visible. Its static badge may show in combat for a readable ID; combat never reads gear statistics or scans ownership. Old verbose preferences remain ignored. No automatic equips, party messages or combat icons are added.
