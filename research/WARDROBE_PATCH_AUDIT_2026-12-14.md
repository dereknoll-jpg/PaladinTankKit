# Forever patch audit — November 14 to December 14, 2026

Scope: WoW Forever only. Research, not an addon change. Confirmed live changes override guide prose. Current item records supply details that patch notes do not specify; silence in patch notes does not establish a mechanic or proc rate.

Primary sources: [official rolling hotfix record](https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-11-2026/2403040), [December class-tuning notice](https://us.forums.blizzard.com/en/wow/t/class-tuning-incoming-%E2%80%93-december-4-7/2438971/1), and [announced December 15 tuning](https://us.forums.blizzard.com/en/wow/t/wow-forever-class-tuning-incoming-december-15/2447984/1).

The rolling record had entries for November 16, 17, 19, 20, 23, 25; December 1, 3, 4, 7, 8, 9, 10, 11. All were reviewed. December 11 was the newest confirmed-live entry found; an announcement dated December 12 describes future maintenance.

## Paladin changes that affect the analysis

| Live date | Change / consequence |
|---|---|
| Nov 16 | Corrected Windfury eligibility and internal cooldown; avoid old extra-proc assumptions. |
| Nov 17 | Tank Soulforge changed from Strength to spell power. |
| Nov 19 | Two-handed Holy-damage talent corrected; irrelevant to shield sets. |
| Nov 23 | Excess weapon procs fixed. |
| Nov 25 | Judgement refresh and Exorcism crit fixes; Oath lasts an hour. |
| Dec 1 | Stamina above 20 grants 15 HP; high-level dungeon damage increased. |
| Dec 3 | Sanctified Judgements/Benediction mana over-refund fixed; Eye for an Eye corrected. |
| Dec 7 | RF all-threat bonus becomes 80%; Fury/Judgement/Holy Shield damage reduced about 18%; Fury absorption becomes 100%; Improved RF reduction becomes 4/8/12%. Holy healing also adjusted. |
| Dec 8–9 | Riding/quest fixes; neck and lesser bracer Defense enchants corrected to +5. |
| Dec 7–11 | Expertise display, item uniqueness and acquisition/cost fixes matter to plans. |

## Announced, excluded from live calculations

December 15 healing changes affect Holy Shock, Oath, Infusion, Illumination and Light’s Vigil. They are scheduled, not confirmed live at this audit. Healing increases must not be applied as Holy Shock damage increases.

## Application checks

- The current runtime reference already contains the reduced Fury coefficients. Applying another blanket 18% reduction would count the same adjustment twice.
- The rotation model uses the current global RF multiplier only where absolute reference threat is reported. It cancels in a gear-swap ratio; Holy’s separate multiplier does not cancel against physical/Nature/Fire damage.
- Fury absorption, Improved RF and the corrected mana refund were checked against the current scoring paths. Emergency cooldowns are excluded from permanent health and cap totals.
- The older November 13 baseline establishes Judgement of Command’s melee/on-hit exception versus other ranged Judgements. This predates the review window but remains relevant; no later reviewed note reverses it.
- Record variants and restrictions individually. A same-name Classic item or an unresolved-source upgraded Forever item is not an acceptable substitute.
- Future gear or client changes need a new check. This audit does not forecast raid tuning or create an absolute safe-HP threshold.

## Source conflicts and missing evidence

- Icy Veins’ stat page still lists 10 HP per Stamina. The confirmed live update overrides it.
- Current [necklace](https://www.wowhead.com/forever/item=249505/formula-enchant-necklace-deflection) and [bracer](https://www.wowhead.com/forever/item=249539/formula-enchant-bracer-superior-deflection) enchant records distinguish +5 neck Defense from +9 Superior Deflection bracer Defense. Recipe teaching text can differ from the learned effect.
- [Wild Leather Armor Kit](https://www.wowhead.com/forever/item=279258/wild-leather-armor-kit) supplies +10 Stamina and +4 Defense, not a generic Classic armor-only bonus.
- [Crafted Justice gloves](https://www.wowhead.com/forever/item=273917/justice-handguards) and [legs](https://www.wowhead.com/forever/item=273916/justice-legguards) share Artisan’s Tier (1). Their export omitted that group. The research filter explicitly limits the crafted variants to one. Later IDs are not silently substituted.
- The export labels some weapon-enchant rates as assumed. Official notes do not establish exact PPM for these enchants. Sensitivity ranges are appropriate; an exact universal ranking is not established.

Full analysis and proposed sets: [Wardrobe review](WARDROBE_REVIEW_2026-12-14.md).
