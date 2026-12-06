# Protection Paladin research — Forever 1.60.1

Reviewed **December 5, 2026**. This is a dated evidence review, a gear-model audit, and a roadmap. It does not certify a universal optimum. Follow-up implementation 1.1.0 adds the BiS catalog, optional gear profiles/set protection, personal farm list, aura assignments and both visual proposals. The research findings below record the model as it stood during review; current implemented formulas are in GEAR_MODEL.md. Taunt recovery and pull debrief remain proposals.

The 1.1.1 follow-up uses native player snapshots, shield mitigation, Spirit/MP5 regeneration and before/after goal ratios. Current formulas, encounter assumptions, source corrections and exclusions are documented in [GEAR_CHARACTER_MODEL.md](GEAR_CHARACTER_MODEL.md). The historical item-score values below are not calibration targets for that model.

## Which advice to trust

Use dated Blizzard hotfixes for changes, current Forever spell/item records for identities and effects, then specialist guides for strategy. When a current tooltip and an older announcement disagree, prefer the current effect and validate against the live client. A guide's page update date does not mean every paragraph was retested. Retail, TBC, Wrath and Era formulas must not enter this model merely because an item/spell has the same name. Historical comments carried onto a Forever database page are not Forever evidence.

| Source | What it contributes | Qualification |
| --- | --- | --- |
| [Icy Veins stats](https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-stat-priority) | Defensive starting point | November 4 text retains pre-release uncertainty and old health conversion. |
| [Icy Veins gear](https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-gear-best-in-slot) | Budget choices and mixed sets | December 1; pre-raid, not a raid-complete ranking. |
| [Method stats/gear](https://www.method.gg/wow-forever/class-guides/protection-paladin/bis-gear-and-stats) | Hit tables, defensive targets and alternatives | December 1; some recommendations explicitly provisional. |
| [Mobalytics / Progress](https://mobalytics.gg/wow-forever/classes/protection-paladin-guide-progress) | Four requested equipment setups | December 4; threat-oriented recommendations, with beta wording still present. |
| [Wowhead Protection stats](https://www.wowhead.com/forever/guide/classes/paladin/protection/stat-priority-pve-tank) | Distinct defensive/balanced/offensive priorities | October 28; useful approximate offensive equivalences, not fixed universal weights. |

The separate [Mobalytics general BiS page](https://mobalytics.gg/wow-forever/bis-lists/protection-paladin) differs from the linked Progress guide, including its necklace. The addon intentionally follows the requested **Progress** variants, not a blend of both lists. All four variant controls were inspected directly; a text-only reader initially showed only the first list.

## Corrections and unresolved disagreements

**Health:** [Blizzard's December 1 hotfix](https://news.blizzard.com/en-us/article/24315281/wow-forever-hotfixes-december-4-2026) sets Stamina above 20 to **15 health per point**, superseding the 10 in both guide explanations. The same hotfix raises damage in level-50+ dungeons by 10%. Old survivability comparisons need reevaluation; this does not mathematically make Stamina the sole desirable stat. Native `UnitHPPerStamina` is already read by TankKit, but its unavailable-data fallback remains 10 and should be revisited with the scoring revision.

**Conversions:** Icy lists 1 AP/Strength and 54 Intellect/spell-crit percentage point; Method lists 2 and 60. Do not average these. Treat these coefficients as unresolved until supported by current client data or a controlled test. Similarly, do not use Icy's 102.34% crushing threshold as a verified constant; Method gives 102.4%. Crit protection and crushing protection are different goals.

**Priorities:** Method starts with Defense and Stamina; Icy starts with Stamina and Defense. Progress accepts greater defensive risk for threat. This is a difference in goals, not sufficient proof that one entire list is wrong. A sensible default is enough survival for the encounter, then efficient threat upgrades. A farm-threat set must never silently replace a progression-survival policy.

**Absorbs:** Blizzard's [October class announcement](https://news.blizzard.com/en-us/article/24302099/world-of-warcraft-forever-class-deep-dives-paladin) described Fury shields as 50% of damage. The [current Fury record](https://www.wowhead.com/forever/spell=20423/seal-of-fury) says **100%, while wearing a shield**. That historical 50% must not be hardcoded. Read actual available aura/absorb values. It also confirms a 30-second Seal and a 3-second taunt; applying Judgement is not evidence to restart the player's Seal timer.

## What the mechanics imply

Blizzard's class design makes Fury's bonus damage constant per swing, so faster swings create more opportunities for Holy damage and shields. Consecration enhances the first four entrants and still damages additional enemies. A model that multiplies full scaling by every enemy overstates large-pack threat. These are reasons to consider weapon speed and target count, not just weapon DPS. [Blizzard class design](https://news.blizzard.com/en-us/article/24302099/world-of-warcraft-forever-class-deep-dives-paladin)

Builds also change the answer. Standard Shieldsworn and Holy Shock tanking give up different talents; Method describes the latter as sacrificing mitigation for offensive tools and potentially needing more resources. Do not presume every Paladin has Iron Creed, Shieldsworn, Sacred Arbiter or the same hit talents. [Method talents](https://www.method.gg/wow-forever/class-guides/protection-paladin/talents)

Retribution Aura can be intentional while tanking. A future aura policy should support the player's chosen Devotion, Retribution or resistance assignment, with rank-aware group coverage, instead of calling a valid choice missing. While off-tanking, an indiscriminate Fury Judgement recommendation can accidentally taunt. Cleanse, Freedom and ally Protection can fill gaps between rotational abilities. These should be optional contextual cues, never automatic casts. [Method playstyle](https://www.method.gg/wow-forever/class-guides/protection-paladin/rotation-and-playstyle)

## Math that should drive the next model

### Survival

For a hypothetical sequence of physical hits with armor reduction `r` and health `H`, physical effective health is:

`EH = H / (1 - r)`

Example: 5,000 health at 50% reduction gives 10,000 physical EH. At the same health and 52% reduction it becomes 10,416.7: **4.17%** higher. At 50% reduction, adding 100 health gives **2%** higher EH. These are illustrative calculations, not predictions for a specific item. Native armor effectiveness at the relevant enemy level is preferable to importing an expansion's armor constant. Armor does not mitigate every damage type, so physical EH is not overall survival.

Block chance and block value are not interchangeable. For a blockable post-armor hit of size `D`, a simple expected block reduction term is `p(block) * min(blockValue, D)`. A 50-point block saves half a 100-point hit, but only 5% of a 1,000-point hit. Actual avoidance-table ordering, charges, attack frequency and spell-block mechanics must be handled separately; an average does not guarantee surviving the next burst.

The commonly recommended level-60 boss Defense reference is 440. Under the guide's 0.04-percentage-point crit-reduction model, 140 additional skill gives 5.6 percentage points. This illustrates the reference; it is not a promise of immunity against every encounter ability. Useful defense above the reference does not become zero. Base skill, talents and temporary bonuses also matter. [Method stats](https://www.method.gg/wow-forever/class-guides/protection-paladin/bis-gear-and-stats)

### Threat

An analytical model would sum each ability's contribution:

`expected threat/sec = sum(uses/sec * expected landed damage * threat modifier)`

Spell Power's marginal value depends on coefficients, landed casts, talents, crit, spell school, target count and uptime. Weapon-speed effects need separate handling from DPS. Defensive procs cannot be valued as permanent stats. This explains why no fixed SP-to-Stamina ratio is optimal everywhere.

Wowhead gives rough **single-target** SP equivalents per useful percentage point: unified hit before melee cap 21; expertise below soft cap 15; crit 12; hit after melee/before spell cap 9; expertise above soft/below hard cap 7.5; haste 7. These are gear/build-dependent approximations. Its boss references are 8% melee hit, 17% spell hit, and 6.5%/14% dodge/parry reduction. They are not instructions to chase every cap at any cost. [Wowhead stat guide](https://www.wowhead.com/forever/guide/classes/paladin/protection/stat-priority-pve-tank)

For a capped stat, compare marginal contributions against the **same baseline with the old item removed**. If hit is 7.5%, the cap is 8%, and a proposed item adds 1%, only 0.5 percentage point is useful to that attack school. The spell contribution may still benefit independently. TankKit already uses a piecewise calculation, but its character totals and units must be verified before calling a cap reached.

### Audit of today's simple score

The existing score is an explicit heuristic. Its Stamina 2, armor 0.05 and SP 1 weights are design choices, not coefficients proven by any of these guides. Haste is weighted 3, differing from Wowhead's approximate offensive 7. Expertise's character API units need verification; the item parser already requires meaningful percentage text. Weapon speed, full set changes, on-use/proc effects, encounter resistances and buff/talent scaling are not simulated.

Therefore the tooltip's `+X%` is **item-score improvement**, not X% more threat, health or damage reduction. A 40-to-44 score is +10%; it says nothing by itself about total character performance. Keep the simple display, improve the model underneath, and do not relabel this as simulation accuracy. The [Forever WoWSims project](https://github.com/wowsims/forever) is a candidate for future offline calibration; no simulation was run for this review.

### Sets, enchants and consumables

Icy favors combining four Tier-0.5 pieces with three Deathbone pieces for a defensive compromise; its expensive list and affordable list serve different budgets. A set-piece upgrade must evaluate the bonus lost and gained across the whole outfit. It also prioritizes Adaptive Combat Assistant for general use, whereas the Progress setups use Weakness Analyzer. Preserve source and purpose rather than silently claiming consensus. [Icy gear](https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-gear-best-in-slot)

Method suggests the Mystic armor-kit family for armor plus spell damage while leveling, with different weapon-enchant and oil options by purpose. Its consumables page marks work in progress and uncertain stacking. Do not implement a blanket stacking recommendation from that text. [Method consumables](https://www.method.gg/wow-forever/class-guides/protection-paladin/enchants-and-consumables)

Icy distinguishes survival/threat consumables, notes shared potion cooldowns and overlapping stat buffs, but even its summary recommends Wizard Oil while later prose says always use Lesser Mana Oil. A future preparation panel should show an optional chosen loadout, not nag about one allegedly mandatory oil. [Icy consumables](https://www.icy-veins.com/wow-forever/protection-paladin-tank-pve-consumables-consumables)

## Implemented BiS label scope

`BisData.lua` records **34 unique items / 67 memberships** in the four Progress setups: 16 Farm, 17 Realistic, 17 Tier 0.5, 17 Full Gold & Farm. The last is displayed as **Max Threat & Damage**. These are **level-60 pre-raid list memberships**, not absolute raid BiS, automatic equip orders, or a guarantee of agreement between authors. “No Gold” is the source's category title, not a claim that training, crafts, quests or vendors have zero incidental costs.

One gold, wrapping tooltip line lists the applicable setups. The existing comparison verdict remains separate. Both displays have independent switches under `/ptk` → Gear advice. Exact item IDs avoid matching the wrong same-name variant. The static badge can display without cached stat data and in combat when the tooltip exposes a public item ID/link; no character/item stat scanning is added. Unknown/secret IDs remain quiet.

Item identity reference: each ID below links to the Forever database, not Classic. The Soulforge Belt is deliberately **226971**, matching the selected belt; it must not silently be replaced with Waistguard 226986 or the Classic-named 22086. Membership comes from the inspected Progress variants; identities were cross-checked through Method's Forever links and the linked database records. No item artwork or guide implementation was copied.

| ID / Forever item record | Item |
| --- | --- |
| [22411](https://www.wowhead.com/forever/item=22411) | Helm of the Executioner |
| [275736](https://www.wowhead.com/forever/item=275736) | Horn of Ve'han |
| [16729](https://www.wowhead.com/forever/item=16729) | Lightforge Spaulders |
| [272411](https://www.wowhead.com/forever/item=272411) | Arcanoweave Cloak |
| [14624](https://www.wowhead.com/forever/item=14624) | Deathbone Chestplate |
| [250590](https://www.wowhead.com/forever/item=250590) | Blessed Plate Bracers |
| [14622](https://www.wowhead.com/forever/item=14622) | Deathbone Gauntlets |
| [272404](https://www.wowhead.com/forever/item=272404) | Vindicator's Belt |
| [14623](https://www.wowhead.com/forever/item=14623) | Deathbone Legguards |
| [14621](https://www.wowhead.com/forever/item=14621) | Deathbone Sabatons |
| [22433](https://www.wowhead.com/forever/item=22433) | Don Mauricio's Band of Domination |
| [17045](https://www.wowhead.com/forever/item=17045) | Blood of the Martyr |
| [22268](https://www.wowhead.com/forever/item=22268) | Draconic Infused Emblem |
| [272438](https://www.wowhead.com/forever/item=272438) | Weakness Analyzer |
| [18396](https://www.wowhead.com/forever/item=18396) | Mind Carver |
| [19321](https://www.wowhead.com/forever/item=19321) | The Immovable Object |
| [13168](https://www.wowhead.com/forever/item=13168) | Plate of the Shaman King |
| [226985](https://www.wowhead.com/forever/item=226985) | Soulforge Wristguards |
| [226990](https://www.wowhead.com/forever/item=226990) | Soulforge Handguards |
| [226971](https://www.wowhead.com/forever/item=226971) | Soulforge Belt |
| [272435](https://www.wowhead.com/forever/item=272435) | Libram of Law |
| [226989](https://www.wowhead.com/forever/item=226989) | Soulforge Faceguard |
| [226987](https://www.wowhead.com/forever/item=226987) | Soulforge Pauldrons |
| [226992](https://www.wowhead.com/forever/item=226992) | Soulforge Chestguards |
| [226988](https://www.wowhead.com/forever/item=226988) | Soulforge Legguards |
| [226991](https://www.wowhead.com/forever/item=226991) | Soulforge Sabatons |
| [22339](https://www.wowhead.com/forever/item=22339) | Rune Band of Wizardry |
| [22336](https://www.wowhead.com/forever/item=22336) | Draconian Aegis of the Legion |
| [250599](https://www.wowhead.com/forever/item=250599) | Stalwart Helm |
| [19426](https://www.wowhead.com/forever/item=19426) | Orb of the Darkmoon |
| [14552](https://www.wowhead.com/forever/item=14552) | Stockade Pauldrons |
| [15421](https://www.wowhead.com/forever/item=15421) | Shroud of the Exile |
| [22383](https://www.wowhead.com/forever/item=22383) | Sageblade |
| [23203](https://www.wowhead.com/forever/item=23203) | Libram of Fervor |

## Five proposed gameplay improvements

1. **Smarter comparisons, same simple verdict.** Choose Balanced, Survival or Dungeon Threat once in settings. Use level/talents, marginal caps, current Stamina conversion, weapon speed, set breakpoints and verified effect exceptions underneath. Validate against offline scenarios before changing defaults. No return of multi-row score clutter.
2. **A small personal farm list.** Pick one of the four BiS setups; a compact settings page shows missing pieces and verified sources, with completed pieces checked off. Cache equipment changes; do not poll bags/nameplates continuously. Keep the gold tooltip membership even when the piece is not an immediate upgrade.
3. **Chosen-aura coverage.** Select a preferred tanking aura; group coverage suppresses redundant reminders where appropriate. Retribution and resistance assignments count as intentional. Reuse the existing warning location, rank checks and alert throttling.
4. **Taunt recovery awareness.** An optional short cue for an actually observed failed Fury taunt, with Swift Judgement readiness only if learned and exposed. Damage landing alone cannot prove taunt success. Never infer resist from a target switch or recommend taunting while off-tanking. Validate combat-readable evidence before promising this feature.
5. **A useful two-line pull debrief.** An opt-in private after-combat summary of readable protection uptime and relevant gaps, using timestamped events already observed. No combat-log flood, public grading, guessed gaps during secret data, or extra sliding icons. Use the result to improve timing between pulls.

## Two proposed visual improvements

1. **A consistent illuminated-metal style.** Reuse the actual spell artwork, with a warm beveled rim, soft inner light and one brief edge sweep when an effect begins. Make Skull/X feel mounted into the rail with the same material. Gold BiS identity uses a tiny crest and restrained light, not an animated full-tooltip border.
2. **Animate state changes, not everything constantly.** Match entry/exit easing across fixed protection icons; show absorb depletion as a smooth light drain only when the real amount is readable. Give an expiring effect a single gentle rim pulse. Keep ready icons fully colored in combat. Honor reduced motion/effects settings and all middle-click hide choices; add no further sliding tracks.

## Validation and release state

The research initially added the static BiS catalog and tooltip. The subsequent 1.1.0 implementation is described in GEAR_MODEL.md and release/RELEASE_NOTES.md. Version 1.1.0 incorporates these changes; public release notes are maintained separately. Automated coverage includes catalog membership, variants, switches, missing/secret data, marginal caps, set breakpoints, ownership events, aura assignments and visual-state safeguards. Browser material inspection is not live-client verification; a game playtest remains necessary before release.
