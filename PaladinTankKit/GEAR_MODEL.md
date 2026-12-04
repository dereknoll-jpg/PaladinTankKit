# Simple Protection gear scoring — local 1.0.8

The visible result is one line: Protection: Yes - +X% upgrade, or Protection: No upgrade. No separate goal rows, raw-stat list, warning block, model footer or Shift expansion is appended. For rings/trinkets, one beneficial replacement is selected and named on that same line.

## Balanced item weights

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

Static item stats are scored. Procs, on-use effects, set bonuses, weapon-speed interactions, resistance encounter specialization and personalized rotations are not simulated. Merely having an equip/use spell is not a reason to reject an otherwise readable item. A missing required-level value is normal on quest rewards. Secondary percentages use native item data/explicit English tooltip percentages, or a meaningful native rating-to-bonus ratio; no retail conversion constants are invented. Healing-only power is not Spell Power and aliases are not summed twice.

The chain/leather leg example scores 42.05 versus 33.8 and gives No. The leather-boot screenshot fixture also scores below its equipped boots and gives No. An old score 35 and new score 42 gives Yes +20.0%. These are baseline item judgments, with no claim that 20% item-score gain means 20% more survivability.

Caching, native tooltip callbacks, patch gating and out-of-combat-only reads remain. The gear page has one display switch and an enemy-level reference; old verbose preferences are ignored. No background gear scans, automatic equips, or chat messages are added.
