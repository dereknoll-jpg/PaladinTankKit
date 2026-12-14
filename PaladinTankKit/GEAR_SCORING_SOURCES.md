# Gear scoring sources

Checked December 14, 2026 for Forever 1.60.1. PTK implements the calculations; extracted records contain factual spell, item and talent parameters.

## Pinned records

Revision: `b052038be26ce017ad0dc92828b91f8b2965dd53` in the community [Forever simulator](https://github.com/wowsims/forever).

- [Spell records](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/core/spelldata/spells_auto_gen.go): ranks, damage, scaling, schools, costs and durations.
- [Item/enchant database](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/assets/database/db.json): effects, rates/evidence status, source metadata and shared-use categories.
- [Paladin talents](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/ui/sim/talents/trees/paladin.json) and [stat identifiers](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/proto/common.proto).

`scripts/build-gear-reference.cjs` extracts runtime records and test fixtures. Input files under `research/gear-source/` are excluded from version control. The generator rejects unsupported payloads, enemy debuffs masquerading as player buffs, unverified rates, conditional maxima and unresolved stacking. Coverage JSON reports actual counts. Structural support does not claim independent log validation of every interaction.

## Behavior and evidence

- [Protection rotation guide](https://www.method.gg/wow-forever/class-guides/protection-paladin/rotation-and-playstyle): ability priority and gameplay context.
- [Holy Strike](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/holy_strike.go), [Consecration](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/consecration.go), [Fury](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/seal_of_fury.go), [Righteousness](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/seal_of_righteousness.go), [protection talents](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/talents_protection.go).
- [EV-0189](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/docs/evidence/EV-0189-holy-strike-versus-and-shieldsworn-strike-crit.md): ordinary Holy Shield block damage versus Shieldsworn crits.
- [Swift Judgement](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/swift_judgement.go): separate free, off-global judgement.
- [Stormhammer EV-0184](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/docs/evidence/EV-0184-masterwork-stormhammer-proc-rate-and-its-chain-lightning.md): observed 0.9 PPM, eligible hits, bounce falloff. The [draft December 14 recount](https://github.com/wowsims/forever/pull/1573) proposes 1.0; the pinned production input remains unchanged.
- [Hand of Justice](https://www.wowhead.com/forever/item=11815/hand-of-justice): ordinary 1%, tripled against Dwarves, two-second cooldown.
- [Maw of Min'loth](https://www.wowhead.com/forever/item=274608/maw-of-minloth): 10% incoming-melee proc, 40 life, three-second cooldown; physical school/defense type from pinned spell 1295065. Effective self-healing is bounded by benchmark incoming damage.
- [Iron Shield Spike](https://www.wowhead.com/forever/item=6042/iron-shield-spike) was reviewed as an applied enhancement. It is deliberately excluded from raw item comparisons, along with other enchants.
- [Storm Gauntlets](https://www.wowhead.com/forever/item=12632/storm-gauntlets), [Naglering](https://www.wowhead.com/forever/item=11669/naglering), [Sanctified Orb](https://www.wowhead.com/forever/item=20512/sanctified-orb), [Mark of Tyranny](https://www.wowhead.com/forever/item=13966/mark-of-tyranny): checked exceptions; no conditional area doubling assumed.
- [Librams](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/sim/paladin/item_librams.go): Invocation, Law, Steadfast and Infusion.
- [Deathbone](https://www.wowhead.com/forever/item-set=124/deathbone-guardian), [Deathbone Surge](https://www.wowhead.com/forever/spell=1299743/deathbone-surge), [Soulforge](https://www.wowhead.com/forever/item-set=1673/soulforge-armor), [Lightforge](https://www.wowhead.com/forever/item-set=188/lightforge-armor), [Imperial Plate](https://www.wowhead.com/forever/item-set=321/imperial-plate), [Justice Battleplate](https://www.wowhead.com/forever/item-set=2108/justice-battleplate): current breakpoints supersede historical Classic comments.

Assumed rates, dummy 100% triggers and item names alone are insufficient for a verified proc value. Retail formulas, realm prices and acquisition time are not imported into the combat score.
