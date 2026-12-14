# Protection gear scoring audit — 14 December 2026

## Finding

The released 1.2.1 scorer includes threat, but its displayed percentage is a combined tank score. It does not provide a complete valuation of weapon procs, on-use items, temporary gear effects or set bonuses. The concern is legitimate. Increasing the threat weight alone would leave substantial errors in place.

This audit adds research, an effect inventory and executable diagnostic comparisons. It does **not** change the installed addon, its weights, wardrobe sets or release version. The results below distinguish released behavior, measured item arithmetic, community evidence and proposed changes.

## What the current percentage means

`GearCharacter.lua` combines three ratios using a weighted geometric mean:

```
upgrade = survivalRatio^0.60 × threatRatio^0.30 × manaRatio^0.10 − 1
```

Those are the Balanced weights. Survival uses 85/10/5; Dungeon Threat uses 30/55/15 and three targets. The weights express a preference between different outcomes. They are not measured laws of Paladin performance.

A 3.4% combined improvement would correspond to an 11.79% modeled threat improvement if survival and mana were unchanged. It does not mean 3.4% weapon damage or 3.4% threat. Conversely, a 44.6% increase to the weapon's printed DPS is not a 44.6% increase to the character's total damage.

The native reader already supplies useful live information: armor, health, mana, Defense, avoidance, block value, spell power, crit, hit, expertise, attack speed, talent modifiers and mana regeneration. The replacement should retain that foundation and correct the calculations built on it.

## Rapier versus Stormhammer

The screenshot compares Dazzling Mithril Rapier, 34–63 damage at 1.70 speed with 8 Agility, against Masterwork Stormhammer, 46–86 at 1.60 with a chain-lightning proc. The hammer requires level 57; the pictured character is level 48. Current Forever item records: [Rapier](https://www.wowhead.com/forever/item=7944/dazzling-mithril-rapier), [Stormhammer](https://www.wowhead.com/forever/item=12794/masterwork-stormhammer).

| Component | Rapier | Stormhammer | Change |
| --- | ---: | ---: | ---: |
| Mean base damage per swing | 48.5 | 66.0 | +36.1% |
| Base weapon DPS, calculated from the shown damage | 28.529 | 41.250 | +44.6% |
| Swings per second before haste | 0.5882 | 0.6250 | +6.25% |
| Agility | 8 | 0 | −8 |

Attack power adds damage to both weapons. Before avoidance, armor, crit and the Agility loss, the same AP changes the relative white-damage gain:

| Declared AP | Rapier white DPS | Hammer white DPS | Increase |
| ---: | ---: | ---: | ---: |
| 200 | 42.815 | 55.536 | +29.7% |
| 400 | 57.101 | 69.821 | +22.3% |
| 600 | 71.387 | 84.107 | +17.8% |

These are arithmetic scenarios, not a read of the player's AP. They exclude Holy Strike, seal damage, Judgement, all other abilities and procs. Faster swings also change seal frequency and eligible proc opportunities. Holy Strike uses weapon damage and normalization rather than simply the printed DPS number.

### Stormhammer's proc

The pinned merged community evidence uses an observed 0.9 PPM rate, priced on base weapon speed. It reports a 70% multiplier for each successive jump, so a 125-damage mean first hit gives 125 + 87.5 + 61.25 = **273.75** before crit, misses and resistance across three targets. Eligible landed weapon hits can give more opportunities than white swings alone; Consecration ticks must not be counted as weapon swings. [Forever log evidence EV-0184](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/docs/evidence/EV-0184-masterwork-stormhammer-proc-rate-and-its-chain-lightning.md)

A newer **draft** recount dated December 14 proposes **1.0 PPM**, still classified as observed rather than final. It is not a merged or server-guaranteed rate. Both rates belong in sensitivity checks; the draft should not silently overwrite the pinned input. [Recount PR #1573](https://github.com/wowsims/forever/pull/1573)

The independent arithmetic script declares one extra eligible Fury hit per landed auto, one Holy Strike opportunity every six seconds, 74.5% melee landing, 86% spell landing, 6% spell crit, no haste and no Nature resistance. Under those assumptions:

| Nominal rate | Chance per eligible hit | Expected procs/minute | Nature DPS, one target | Nature DPS, three available targets |
| --- | ---: | ---: | ---: | ---: |
| 0.9 PPM, pinned baseline | 2.40% | 1.520 | 2.805 | 6.142 |
| 1.0 PPM, draft sensitivity | 2.67% | 1.689 | 3.116 | 6.825 |

These are **illustrations**, not a complete rotation simulation. Actual ability cadence, trigger eligibility, target survival and resists change them. The three-target column assumes every bounce has another valid target. Nature damage does not receive Righteous Fury's additional Holy-only multiplier. The hammer is a substantial base-weapon improvement; its proc still needs a frequency model rather than valuing 105–145 as if it happened every swing. [Righteous Fury](https://www.wowhead.com/forever/spell=25780/righteous-fury)

### What can and cannot be concluded about 3.4%

The released result is incomplete because the proc contributes zero and important rotation components are absent. It cannot be defended as a complete Protection valuation. Equally, replacing it with an invented 20%, 30% or 44.6% overall upgrade would not be justified.

The screenshot does not contain the native snapshot needed to reconstruct the exact comparison: AP, spell power, hit, crit, expertise, talents, learned ranks and encounter assumptions. Future-level scoring currently raises the evaluation level but retains today's character stats and spell ranks. The level-57 label is therefore a conditional comparison using current stats, not a prediction of the fully leveled character.

## Confirmed implementation gaps

| Area | Released behavior | Consequence / correction required |
| --- | --- | --- |
| Weapon and item effects | Tooltip scanner flags conditional text, but the character evaluator does not numerically consume generic effects | Proc damage, extra attacks, temporary buffs, absorbs and on-use effects can be worth zero |
| Holy Strike and Judgement | Not included in the threat calculation | Weapon damage, speed, spell power and hit can have the wrong marginal value |
| Consecration description | First damage match wins | A description containing 96 base plus 216 additional damage on the first four enemies reads as 96; first-four-target damage is omitted |
| Fury frequency | Uses melee miss, without the originating swing's dodge/parry losses | Overstates seal contributions; distorts hit/expertise and speed comparisons |
| Holy Shield damage | Block damage receives the spell-crit multiplier | Conflates on-block damage with the separate Shieldsworn strike |
| Shieldsworn strike | Not included | Misses talent-dependent Holy Strike interactions, damage and resource effects |
| Survival | Mean physical-hit model plus a fixed 20% magic share | No crushing table or modeled Holy Shield/Redoubt windows; encounter spike risk is not represented |
| Fury protection | Absorb contribution omitted | Faster weapon / seal interactions can affect survival as well as threat |
| Physical threat | Assumes 40% enemy armor reduction | No encounter-specific enemy armor or glancing model |
| Conditional gear | No general creature-type, zone or debuff model | Undead-only bonuses or threat-reduction effects cannot be treated as unconditional upgrades |
| Temporary native buffs | Some temporary Defense is deferred; no complete gear-proc baseline normalization | Adding a proc registry without subtracting existing active procs could double-count them |
| Future items | New required level with old stats/ranks | A future recommendation needs a short requirement label and explicitly limited internal assumptions |

Forever log evidence distinguishes non-critting Holy Shield block damage from the separate Shieldsworn strike, which can crit at a spell-like multiplier. That requires two damage events in the model, not one shared crit rule. [EV-0189](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/docs/evidence/EV-0189-holy-strike-versus-and-shieldsworn-strike-crit.md)

### Reproducible checks

`scripts/probe-released-gear.cjs` loads the released Lua evaluator through the existing WoW mock. It compares the real Stormhammer ID and effect flags against an otherwise identical plain weapon in nine AP/SP scenarios. **All nine return identical values**, proving the effect contributes nothing in those fixtures. A separate assertion reproduces the 96-versus-312 Consecration parsing problem.

The harness also tries a proc-only correction and a hypothetical 45% survival / 50% threat / 5% mana preference. For one declared AP400/SP100 fixture:

| Diagnostic | Combined improvement |
| --- | ---: |
| Released calculation | +1.704% |
| Add illustrative proc, keep released weights | +2.339% |
| Add same proc, use hypothetical 45/50/5 | +4.158% |

**None is a proposed final verdict for the player's screenshot.** The exercise shows that proc support and preference weights are separate issues. Those prototypes still lack Holy Strike, Judgement, glancing, Fury absorption and a complete combat table.

## Loot and effect coverage

The pinned Forever community database was screened for Phase 1 records, required level at most 60 where present, item types 1–14 and no explicit class restriction excluding Paladins. It contains **6,045 matching records**, of which **695 have item-effect metadata**. There are 210 with top-level rate metadata and 146 with on-use metadata; those groups overlap. [Pinned database](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/assets/database/db.json)

| Exclusive source group used for this inventory | Effect-bearing records |
| --- | ---: |
| Drop | 320 |
| Quest | 88 |
| Crafted | 75 |
| Vendor | 85 |
| Unknown in this export | 127 |

This is an **effect-review inventory**, not 695 validated effects or recommended Paladin items. The broad filter includes raid sources, unsuitable armor and unusable weapons. A record with no minimum level is retained. Source priority is quest, crafted, drop, vendor, unknown, so an item with several sources appears once. Metadata status codes remain uninterpreted in the CSV rather than being presented as proof.

### Representative items that prevent a weapon-only fix

| Item and acquisition category | Effect that needs consideration | Modeling requirement |
| --- | --- | --- |
| [Stormhammer](https://www.wowhead.com/forever/item=12794), crafted | Nature chain lightning | Eligible hit rate, jump falloff, spell outcomes and available targets |
| [Thrash Blade](https://www.wowhead.com/forever/item=17705), Maraudon quest | Extra attack | Queued-attack rules, seal interaction and rate uncertainty; an assumed database rate is not a measured rate |
| [Flurry Axe](https://www.wowhead.com/forever/item=871), BoE | Extra attack | Proc eligibility, queue interaction and any allowed chaining; not a flat DPS bonus |
| [Hand of Justice](https://www.wowhead.com/forever/item=11815), dungeon | Extra attack | Current tooltip is 1%, tripled against Dwarves, with a 2-second cooldown; generic 3% metadata would overvalue ordinary targets |
| [Naglering](https://www.wowhead.com/forever/item=11669), dungeon | Reactive Arcane damage | Incoming qualifying hits, damage school and target count alongside its permanent stats |
| [Force of Will](https://www.wowhead.com/forever/item=11810), dungeon | Temporary damage reduction | Incoming trigger rate, uptime, cooldown and damage-event rules; do not count as permanent reduction |
| [Sanctified Orb](https://www.wowhead.com/forever/item=20512), Paladin quest | On-use mana, with area condition | Spell uptime recovered, fight length, cooldown and zone condition |
| [Mark of Tyranny](https://www.wowhead.com/forever/item=13966), quest | Temporary maximum health, doubled in specified areas | Keep its 15-second use separate from permanent health; current Forever tooltip supersedes old armor comments |
| [Cloudkeeper Legplates](https://www.wowhead.com/forever/item=14554), BoE | 100 AP for 30 seconds on a 15-minute cooldown | Burst availability versus repeated-pull average; not 100 permanent AP |
| [Mind Carver](https://www.wowhead.com/forever/item=18396), dungeon | Spell-triggered stacking enemy cast slowdown | Current proc is utility against casters, not a stacking self spell-power buff |
| [Seal of the Dawn](https://www.wowhead.com/forever/item=13209), quest | Creature-restricted AP | Apply only to qualifying targets; not universal AP |
| [Ebon Hilt of Marduk](https://www.wowhead.com/forever/item=14576), dungeon | Damage effect and threat-reduction metadata | Validate the threat effect explicitly; more damage need not mean proportionally more threat |

The current item tooltips and current log evidence take priority over historical comments attached to Forever pages. Some comments still describe the 2005 items.

### Set bonuses

Only Deathbone and Soulforge have explicit set definitions in the released model. Selected static bonuses are included. Breaking a recognized proc breakpoint produces a protective No rather than a quantitative comparison, while gaining the proc has no modeled benefit.

Deathbone's 4-piece resistance bonus is missing from that static table. Its temporary spell-power proc needs incoming-hit and cooldown modeling. Soulforge's temporary spell-power proc also needs its actual eligible trigger rate; a dummy trigger's 100% metadata is not a 100% buff uptime. Its later utility breakpoint is not represented. [Deathbone](https://www.wowhead.com/forever/item-set=124/deathbone-guardian), [Soulforge](https://www.wowhead.com/forever/item-set=1673/soulforge-armor)

Set evaluation must count the **entire equipped outfit before and after** a swap. Procs must be removed and added along with the item. The same applies to weapon enchants and existing active effects. Averaging a temporary Defense proc into permanent Defense must never certify crit immunity during its downtime.

## Recommended scoring design

1. **Evaluate outcomes first.** Project the same full character and outfit before/after the swap. Calculate sustained single-target threat, small-pack threat, opening threat, incoming damage, burst survival and mana-limited ability uptime separately. Mana should affect the rotation it sustains rather than receiving arbitrary damage credit.
2. **Complete the Forever rotation.** Include learned Holy Strike and Judgement ranks, the chosen seal, Consecration's first-four-target behavior, both Holy Shield damage mechanisms, applicable talents and the actual combat tables. White swings, abilities, spell hits and block reactions require separate trigger streams.
3. **Add a compact, sourced effect registry.** Each supported effect needs its item/spell ID, school, amount, trigger family, flat chance or PPM convention, internal cooldown, duration, stacks, target restrictions and evidence status. Handle direct damage, DoTs, queued extra attacks, temporary stats, absorbs, reactive effects, mana uses and set procs as distinct families. An effect name alone cannot supply a proc rate.
4. **Separate steady performance from cooldown windows.** Use explicit pull and boss scenarios, identical for both items. A use available at pull has a different value from its long-run average. Track shared cooldowns and finite encounter duration. Temporary mitigation should be evaluated as active/inactive states, with downtime risk preserved.
5. **Give threat more influence once survival is adequate.** Balanced should not bury weapon damage and seal interactions. Preserve warnings/guards against shield loss, unsuitable armor and dangerous defense losses. Determine survival needs from the selected enemy level and actual attack table. Any final combined percentage remains a defined preference score; no source can prove that one fixed survival/threat split is universally correct.
6. **Preserve a short tooltip.** Continue one Yes/No and a percentage for supported comparisons. A percentage needs a consistent definition: a combined Protection score is not a TPS percentage. When a changed effect is unsupported and could change the verdict, use a short neutral status such as “Effect not rated” rather than a precise-looking guess. An unchanged unknown effect should not automatically suppress every unrelated comparison, but interactions with changed gear still need checking.
7. **Rebuild wardrobe rankings after the evaluator is corrected.** Budget, Hit-Capped + AV and All-in should be optimized as complete outfits against the same goals. Source rarity, quest exclusivity, profession requirements and current market costs belong in acquisition planning. They should not inflate the combat percentage. The existing sets are stat-target plans, not proof of a global best outfit once effects are modeled.

### Validation required for a production replacement

- Permanent stats: native before/after equip snapshots with Kings, talent conversions, armor and shield changes; no double-counted buffs.
- Abilities: rank-specific Holy Strike, Judgement, Fury, Consecration and both Holy Shield event types against current Forever descriptions and logs.
- Effects: trigger-family tests, PPM versus flat-chance tests, hit/crit/resist handling, bounce falloff, DoT refreshes, shared cooldowns and queued-attack interactions.
- Sets: gain/loss of every supported breakpoint, including temporary effects and resistance bonuses.
- Scenarios: one versus several targets, short pulls versus sustained bosses, target-type restrictions, different Defense/hit/expertise states and unavailable future items.
- Performance: cache validated permanent item/effect data; refresh the character snapshot on relevant events; no repeated background scan of the entire loot catalog.

## Files and reproducibility

- `gear-effect-inventory.csv`: 695 effect-bearing records for review.
- `gear-effect-coverage.json`: scope, pinned revision, counts and input SHA-256.
- `stormhammer-arithmetic.json`: exact displayed-weapon arithmetic and explicit proc scenarios.
- `released-weapon-probe.json`: nine released-Lua comparisons plus the Consecration parser reproduction.
- `../scripts/audit-stormhammer.cjs`: independent arithmetic assertions.
- `../scripts/probe-released-gear.cjs`: executable released-model diagnostics using existing project dependencies.
- `../scripts/audit-gear-effects.cjs`: inventory generator; supply the pinned database JSON as its first argument. The full third-party database is not bundled in these research outputs.

The arithmetic and diagnostic scripts passed on December 14. These checks establish the audited gaps and declared scenarios; they do not validate a replacement model or establish the player's exact future-level upgrade percentage.
