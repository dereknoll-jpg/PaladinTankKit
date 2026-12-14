# Archived raid-entry audit — December 13

Historical 1.2.3 plans. Current goals and enhancement requirements are in [WARDROBE_PLAN.md](WARDROBE_PLAN.md). The working snapshot and audit scripts now validate the revised plans; use the published 1.2.3 Git tag to reproduce this archived audit.

Checked December 13, 2026. Scope: Forever 1.60.1, level 60, ordinary boss melee from a level-63 attacker. This is an independently assembled acquisition plan, not a proof of globally optimal gear or permission to tank every encounter.

## Decision

Replace the four guide outfits with three plans: **Budget**, **Hit-capped + AV**, and **All-in**. Budget requires no Auction House purchase, profession-exclusive craft, Reals or AV reputation. The second adds reputation/currency farming without expensive BoE epics. All-in permits costly crafts and world epics. Defense comes first, useful hit next, then the remaining survival/threat/mana tradeoffs. Cost means both purchase cost and acquisition work; none is a shortest-farm proof.

| Plan | Defense | Melee hit | Permanent SP | Required investment |
| --- | ---: | ---: | ---: | --- |
| Budget | 440 | 5.3% | 83 | Dungeons and quests |
| Hit-capped + AV | 440 | 8.8% | 83 | AV exalted, 200 Reals, summon access |
| All-in | 441 | 8.0% | 188 | AV, 250 Reals, crafted/world epics, Blacksmithing, Faire tickets |

These totals assume level 60, 300 trained Defense, 5/5 Anticipation (+20 Defense) and 3/3 Precision (+3% hit). No racial hit, enchants, consumables or temporary buffs are required. Without Precision, item hit is 2.3%, 5.8% and 5.0% respectively; do not call the second or third set capped on an untalented character. Native comparison totals already include talents, so those are never added again to the live snapshot. [Precision's Forever record](https://www.wowhead.com/forever/spell=20189/precision) grants up to 3% to attacks and spells.

The item facts below use Forever item pages, not their mixed-era historical comments. The reproducible cross-check is a small [pinned community item snapshot](../research/raid-entry.json), revision `aedc2989f8d03515f6d7200dd56c0d093452cf47`. Run `node scripts/audit-raid-entry.cjs` from the repository root. The audit adds static set bonuses once and excludes buffs, enchants and proc uptime.

## The plan

| Slot | Goal | Defense | Acquisition |
| --- | --- | ---: | --- |
| Head | [Golem Skull Helm](https://www.wowhead.com/forever/item=11746) | 8 | BRD, Magmus |
| Neck | [Horn of Ve'han](https://www.wowhead.com/forever/item=275736) | 5 | Hyjal quest chain, Work Well Done |
| Shoulders | [Stoneform Shoulders](https://www.wowhead.com/forever/item=13955) | 7 | Scholomance, Kirtonos; summon access required |
| Back | [Redoubt Cloak](https://www.wowhead.com/forever/item=18495) | 7 | Dire Maul North Tribute |
| Chest | [Deathbone Chestplate](https://www.wowhead.com/forever/item=14624) | 17 | Scholomance final rooms |
| Wrists | [Magically Sealed Bracers](https://www.wowhead.com/forever/item=18351) | 5 | Dire Maul West, Kalendris |
| Hands | [Deathbone Gauntlets](https://www.wowhead.com/forever/item=14622) | 10 | Scholomance final rooms |
| Waist | [Deathbone Girdle](https://www.wowhead.com/forever/item=14620) | 9 | Scholomance final rooms |
| Legs | [Deathbone Legguards](https://www.wowhead.com/forever/item=14623) | 13 | Scholomance final rooms |
| Feet | [Deathbone Sabatons](https://www.wowhead.com/forever/item=14621) | 10 | Scholomance final rooms |
| Ring | [Ring of Demonic Potency](https://www.wowhead.com/forever/item=18315) | 7 | Dire Maul East, Alzzin |
| Ring | [Naglering](https://www.wowhead.com/forever/item=11669) | 5 | BRD, Argelmach |
| Trinket | [Force of Will](https://www.wowhead.com/forever/item=11810) | 4 | BRD, Angerforge |
| Trinket | [Sanctified Orb](https://www.wowhead.com/forever/item=20512) | 0 | Paladin class quest, Forging the Mightstone |
| Weapon | [Mastersmith's Hammer](https://www.wowhead.com/forever/item=18048) | 0 | UBRS, Goraluk Anvilcrack |
| Shield | [Draconian Deflector](https://www.wowhead.com/forever/item=12602) | 10 | UBRS, Drakkisath |
| Set | Deathbone two-piece | 3 | Included once |
| **Total** | **300 trained + 20 Anticipation + 120 equipment/set** | **440** | No Defense enchant assumed |

Anticipation currently grants [4 Defense per rank, 20 at five ranks](https://www.wowhead.com/forever/spell=20096/anticipation). Four ranks leave this exact outfit at 436. Low trained Defense also leaves a deficit. Check the live character sheet; possessing the items alone does not establish immunity. A relic is not a prerequisite for this plan, so buying a 50-Real Libram is not on the required checklist.

## What changes from the old Farm (No Gold) list

These are **equipment contributions**, not complete character-sheet totals:

| Stat | Old Farm list | Raid entry | Difference |
| --- | ---: | ---: | ---: |
| Defense, including static Deathbone bonus | 58 | 120 | +62 |
| Armor, including item bonus armor | 5,993 | 6,140 | +147 |
| Stamina | 160 | 156 | -4 |
| Intellect | 78 | 61 | -17 |
| Strength | 59 | 18 | -41 |
| Permanent Spell Power | 149 | 83 | -66 |
| Item hit | 4.7% | 2.3% | -2.4 percentage points |
| Deathbone dodge/parry reduction | 0% | 2% | +2 points against each |

The old outfit reaches only 378 Defense under the same trained-skill/talent assumptions. That is 2.48% residual ordinary boss crit chance in the 5.6%-minus-Defense model, before other effects. The new outfit removes that exposure by construction. This is a safety-first trade, with lower health and threat stats; it is not better in every dimension.

Deathbone Girdle replaces Vindicator's Belt to gain 9 Defense and finish the five-piece bonus. Defense jewelry replaces the two offensive rings. Dropped bracers and cloak replace crafted/currency pieces. A dungeon shield replaces AV exalted. Force of Will and the class-quest orb replace the 125-Real offensive trinket and dragon-specific emblem. Mastersmith's Hammer supplies 1% hit and 10 Stamina, giving up 4 SP versus Mind Carver. This is a conscious hit/health trade, not a claim that its slower swings are free. The five-piece [Deathbone bonuses](https://www.wowhead.com/forever/item-set=124/deathbone-guardian) supply +3 Defense, +5 resistances and 2% dodge/parry reduction; its 70-SP proc is not counted as permanent SP.

The comparison explains why I would stop calling every guide-selected item absolute BiS. [Method](https://www.method.gg/wow-forever/class-guides/protection-paladin/bis-gear-and-stats) also prioritizes 440 Defense and 8% hit, but explicitly describes evolving assumptions and expensive options. Its recommendations are useful candidates, not proof that a particular affordable outfit meets both goals.

**This plan is not hit-capped or crush-capped.** Eight percent melee hit is a threat target, not a universal minimum that decides whether a raid can be entered. Seventeen percent spell hit and expertise hard cap are not affordable-entry requirements either. Encounter damage, health, resistances, healers and actual threat demand still matter. I cannot honestly claim a universally safe, cheapest set satisfying every cap from these sources.

If the one-time Sanctified Orb reward was forfeited, retain an appropriate existing second trinket; the Defense calculation is unchanged, but the listed SP is not.

## Hit-capped and all-in changes

Slots omitted below retain the Budget item. Relics are optional in the first two plans.

| Slot | Hit-capped + AV | All-in |
| --- | --- | --- |
| Head | Helm of the Executioner | [Stalwart Helm](https://www.wowhead.com/forever/item=250599) |
| Neck | Horn of Ve'han | [Orb of the Darkmoon](https://www.wowhead.com/forever/item=19426) |
| Shoulders | Stoneform Shoulders | [Stockade Pauldrons](https://www.wowhead.com/forever/item=14552) |
| Wrists | Magically Sealed Bracers | [Warder's Wristguards](https://www.wowhead.com/forever/item=250583) |
| Legs | [Legplates of Vigilance](https://www.wowhead.com/forever/item=22328) | Legplates of Vigilance |
| Ring 1 | [Ring of Awareness](https://www.wowhead.com/forever/item=272409) | Ring of Awareness |
| Ring 2 | [Don Julio's Band](https://www.wowhead.com/forever/item=19325) | Don Julio's Band |
| Trinket 1 | [Defender's Grip Stabilizer](https://www.wowhead.com/forever/item=272440) | Defender's Grip Stabilizer |
| Weapon | Mastersmith's Hammer | [Sageblade](https://www.wowhead.com/forever/item=22383) |
| Libram | Not required | [Libram of Law](https://www.wowhead.com/forever/item=272435) |

The hit plan exchanges 9 Defense from Force of Will → Stabilizer, gains 2 from the legs and 2 from the rings, and spends 8 replacing the helm and 5 replacing the other ring: net zero Defense. Hit is 1.5 helm + 1.3 neck + 1 legs + 1 ring + 1 weapon + 3 Precision = **8.8%**. The extra 0.8% receives no boss melee-hit benefit, but remains useful to spells below their cap. Dropping the five-piece Deathbone bonus also loses its 2% dodge/parry reduction; the checklist does not hide that trade. The native item-advice set guard may therefore advise retaining a piece despite its presence in a different plan.

Don Julio's supplies the AV component. The shield remains Draconian Deflector: replacing its 10 Defense with The Immovable Object would break immunity in these exact outfits. AV access is not a reason to recommend every AV item.

All-in adds 3 Defense at shoulders and 3 at wrists, then spends 5 at the neck: **441** final Defense. Stalwart's 2% hit, Don Julio's 1%, Vigilance's 1%, Sageblade's 1% and Precision's 3% give **8.0%**. Stalwart 38 + neck 22 + shoulders 12 + wrists 7 + Orb 15 + Sageblade 94 = **188 permanent SP**. This allocation retains inexpensive Deathbone core pieces because their Defense is needed; buying purple pieces in every slot would not be an improvement by itself.

This is a strong cap-constrained high-investment recommendation, not a proven universal maximum. In particular, Flurry Axe/other extra-attack procs, encounter damage mix, weapon speed, Fury absorption, Holy Strike and Judgement rotations require a fuller simulation than the current tooltip model. I will not label a complete mathematical optimum from a partial model. No raid drop is included. Profession-exclusive wrists require access to self-crafted Blacksmithing; a non-smith alternative is Magically Sealed Bracers plus Horn of Ve'han, yielding 443 Defense, 9.3% hit and 159 permanent SP under the same talent assumptions.

## Level-62 targets

At player level 60 the ordinary crit-immunity reference is **425 / 430 / 435 / 440 Defense** against levels **60 / 61 / 62 / 63**. It follows `5 * enemyLevel + 125`, from 5% baseline crit and .04 percentage points per Defense. At 435 versus level 63, 0.2% crit exposure remains. Against level 62, the current melee-hit reference is 6%; a tank exclusively doing that content can spend 5 Defense points elsewhere after reaching 435. All three saved plans still target level-63 bosses because they are raid-entry plans. Change the enemy-level reference in Gear Options for item advice appropriate to dungeon targets; do not carry a level-62 immunity claim into a boss fight.

## Time and gold

Budget requires **0g of AH/crafted purchases**, **0 Reals**, and **no AV reputation**. The hit plan requires **200 Reals** (125 trinket + 75 ring), AV exalted and the vendor's gold price. Its only epic is the AV reputation ring, not a BoE world epic. All-in requires **250 Reals**, the AV vendor purchase, **1,200 Darkmoon tickets**, expensive crafts/world shoulders and self-crafted wrists. Actual market gold is unknown. None makes repairs, travel, consumables, summons or time free; no total hours or realm prices are fabricated.

Farm overlapping routes: Scholomance for all five Deathbone pieces plus shoulders; BRD for helm, ring and trinket; DM West for wrists; DM North Tribute for cloak; DM East for the other ring; UBRS for weapon and shield. Complete the Hyjal and class-quest rewards alongside those runs. Tribute and Kirtonos require suitable groups/access. The hit/all-in legs require Jarien/Sothos summon access in Stratholme, not an ordinary end-boss kill; joining someone with the summon avoids completing the full Tier 0.5 chain yourself.

For an individual item with personal acquisition probability `p` per eligible kill, expected kills are `1/p`; kills for at least 90% acquisition chance are `ceil(log(.1)/log(1-p))`. For illustration only, a 20% personal chance gives five expected kills and eleven for 90%; at an assumed 30 minutes each, 2.5 expected hours and 5.5 hours for 90%. Competing rolls reduce personal probability. Several wanted items in one run overlap, so adding independent farm times overstates the total. None of this supplies a measured completion time for this set.

## Audit of the supplied scoring prompt

| Proposal | Decision |
| --- | --- |
| Treat Forever as a literal 1.12 API client | Do not. Prefer supported native readers already working in this client: `UnitDefenseSkill`, `GetShieldBlock`, `C_Item.GetItemStats` and structured tooltip data. The [Forever API inventory](https://warcraft.wiki.gg/wiki/Module:Wowapi/data/patch/forever/function) documents modern functions. English tooltip parsing remains a fallback; do not scan the player's visible tooltip. |
| Add Anticipation to native Defense again | Do not. Native totals already include it. |
| Level × 5 + 140 Defense | Appropriate ordinary +3 boss reference under the 5.6% / .04 rule, not every enemy. Same-level reference is level × 5 + 125; vary with enemy level. Defense still improves avoidance above crit immunity. |
| Add 30 block whenever Holy Shield is talented | Reject permanent uptime. A learned talent is not an active buff or remaining charges. Rank zero is also truthy in Lua. Current gear comparisons defer short block buffs instead of treating them as permanent. |
| 102.4 coverage | Useful conventional reference, but do not mix own-level percentages with already enemy-adjusted values. The current analytical gear model caps its actual outcome table but **does not simulate crushing blows or Holy Shield uptime**. It must not claim full crush-cap modeling. |
| Always use 4% base miss | Unresolved against current model's 5% assumption. The [Forever stat guide](https://www.wowhead.com/forever/guide/classes/paladin/protection/stat-priority-pve-tank) uses 4% in its coverage explanation. Do not silently combine that with a different combat-table convention. Native/log verification remains needed before changing this input. |
| Negative weight for excess dodge/parry | Reject an arbitrary penalty. Survival benefits remain real; expected block opportunities already fall when avoidance fills the table. A defensible threat penalty requires actual proc/rotation modeling. |
| Stamina, Kings, Strength and Intellect | Use native HP-per-Stamina and live shield values; apply Kings/talents once to replacement deltas. Strength's block contribution uses the shield talent multiplier. Intellect adds 15 mana per incremental effective point. Spirit uses native regeneration calibration and casting rules. |
| Increase permanent Stamina value during Bulwark | Do not make loot advice flip during an eight-second emergency cooldown. Modeling that absorb requires an explicit encounter/uptime assumption. |
| 8% melee / 17% spell / 6.5–14% expertise | Boss offensive references, not leveling constants. Existing comparisons use enemy level and actual current totals; excess hit/expertise supplies no invented damage. |
| More cap rows on every gear tooltip | Declined to preserve the requested one-line Yes/No result. Goal membership remains a separate optional gold line. |

One confirmed correction is implemented: Consecration benefits from spell critical chance. The [community implementation](https://github.com/wowsims/forever/blob/aedc2989f8d03515f6d7200dd56c0d093452cf47/sim/paladin/consecration.go) rolls hit and crit for its ticks, consistent with the Forever guide. Expected damage now includes the ordinary 50% spell-crit bonus. The test isolates Consecration so another spell cannot hide a regression.

There is also a source conflict in leveling spell-hit references: the Wowhead guide lists 4/6/11/17% for equal/+1/+2/+3, while the [simulator's evidence discussion](https://github.com/wowsims/forever/issues/76) uses 4/5/6/17% and explicitly marks higher-level results as not re-verified on its cited live build. This update retains the documented guide table instead of silently presenting either source as measured certainty. The default +3 boss reference agrees at 17%; exact +1/+2 modeling remains a validation item.

The overall percentage is still a limited analytical estimate, not exact TPS, a full encounter simulation or mathematical proof of best-in-slot. Missing rotation details, crushing, proc uptime and current prices prevent an honest claim of perfection. The player-based reader, shield/armor effects, mana regeneration and capped marginal stats are a sounder basis than copying the supplied fixed-weight prompt wholesale.
