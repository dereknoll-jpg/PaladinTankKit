# Character-based Protection comparisons

Version 1.2.3 fixes outfit availability: unchanged items are read by identity for effects and sets, so statless librams and unresolved secondary stats elsewhere cannot suppress a comparison. Nil optional shield/cost getters fall back to working alternatives. Pending comparison data retries quietly. Maw of Min'loth's built-in physical lifesteal is included; applied enchants and shield spikes are excluded.

Local development update, December 14, 2026. Client: WoW Forever 1.60.1.

## Display and controls

The tooltip is `Protection: Yes - +X% piece upgrade` or `Protection: No upgrade`. A positive player-based recommendation adds `Overall Protection: +Y% estimated`. Future items can show their required level, and rings and trinkets can identify the replacement slot. Coverage flags stay internal. Pending native data is retried up to four times while the same tooltip is open.

Gear advice and character-based comparisons retain their existing toggles. Disabling character-based comparisons retains the archived fixed-weight evaluator. Goals remain Balanced, Survival and Dungeon Threat. No combat icons or breakdown rows are added. Gold wardrobe membership is separate from the verdict.

Both percentages use the same Protection goal. The overall estimate compares the two full outfits. The piece estimate divides the modeled swap gain by the equipped item's contribution. To measure that contribution, evaluate the same character with the slot's raw stats, effects and lost set breakpoints removed. The baseline keeps the equipped weapon speed and shield capabilities so a hand-slot comparison measures gear within the same role. An empty slot or an equipped piece with no positive modeled contribution has no piece percentage. Fixed-weight mode shows only its item comparison.

## Native snapshot and talents

On-demand, out-of-combat reads supply health, armor, mana, attributes, Defense, avoidance, shield value, AP, weapon damage/speed, school spell power, hit, crit, expertise, haste and regeneration. Native totals already include permanent talents and long-duration buffs. These are not applied twice.

The current Forever talent IDs and localized names resolve ranks. Incremental stats use Divine Strength, Divine Intellect, Toughness, Shield Specialization, Reverence and Champion of the Light. The rotation uses Improved Seals, Holy Shield, Shieldsworn, Redoubt, Reckoning, Iron Creed, Improved Righteous Fury, Improved Judgement, Benediction, Holy Conduit, Divine Precision, Consecrated Ground, Sanctified Judgement, Sacred Arbiter, Vengeance and Conviction. Anticipation, Precision and other static native contributions remain in the snapshot.

Learned ranks determine available abilities. Holy Shield and Holy Shock additionally require their current talent. Exorcist knowledge permits Exorcism against ordinary targets. Bulwark and other emergency cooldowns are not assumed permanently active or automatically spent by the scorer.

Active Holy Shield, Redoubt, Iron Creed, Vengeance and supported gear stat procs defer the snapshot rather than being mistaken for permanent equipment. Missing/protected required data also defers comparison. Native spell costs are preferred, including current talent adjustments. Unresolved percentage-of-base-mana costs never become free spells.

## Complete outfit comparison

The actual replaced item is removed and the candidate added. Supported effects on other equipped items remain in both loadouts. Each ring/trinket slot is evaluated separately. Whole-outfit counts determine gained/lost set breakpoints. Native item reads are cached; the full loot catalog is never scanned during gameplay.

Stat projection uses native HP per Stamina, Kings, talent multipliers, Strength/AP/block value, Intellect/mana/SP, Defense and avoidance deltas. Spirit follows Forever's 50-point breakpoint, calibrated with native regeneration and casting share. MP5 applies while spending mana. Weapon AP, speed, normalized strike damage and haste are separate inputs.

Item links are normalized to enchant ID zero before reading stats or effects, accommodating native readers that include or exclude enchants. Applied stat enchants, enchant procs and shield spikes never make an equipped piece beat an otherwise better unenchanted drop. Native character totals remain the common baseline for both loadouts; the swap changes raw item stats and built-in effects only.

## Mana-limited rotation

Both outfits face the same 60-second reference. Balanced/Survival use one attacker; Dungeon Threat uses three. The existing enemy-level offset remains 0–3.

The active-tank reference includes white swings, Fury (Righteousness before Fury is trained), seal upkeep, Judgement, talented Swift Judgement, Holy Strike, Holy Shield, Consecration, talented Holy Shock, eligible Exorcism, an execute allowance for Hammer of Wrath and active Retribution Aura. It does not assume seal twisting, deliberate taunt manipulation or hard-casting Holy Wrath while tanking.

Cooldowns, costs and global-time budgets constrain frequency. Seal upkeep is reserved; Consecration gains pack priority and Holy Shock gains priority when talented. Sanctified Judgement refunds the judged seal's cost. Shield Specialization's block return uses its three-second cooldown; Shieldsworn's strike return is separate. Mana therefore affects sustainable casts.

Holy Strike uses normalized weapon damage, its rank's weapon percentage and SP coefficient. Iron Creed modifies its threat and protection window. Ordinary Holy Shield block damage cannot crit; the separate Shieldsworn strike can. Consecration includes the first-four-target bonus and coefficient. Fury requires a landed originating swing; its hit adds eligible weapon-proc opportunities and an estimated non-stacking absorb. Judgements use ranged outcomes. Divine Precision improves Holy spell hit without improving Nature/Fire procs.

White damage includes glancing and avoidance. Enemy physical armor throughput is an explicit 60% reference. Holy damage receives RF's additional multiplier; its global multiplier cancels in ratios. Holy Shield retains its separate threat multiplier. Vengeance uses expected eligible critical-event frequency and bounded stacks.

## Effects and temporary states

The compact registry supports sourced direct/chain damage, DoTs, extra attacks, temporary stats, mana uses, absorbs and reactive damage. Each record needs a supported payload, eligible trigger stream, usable rate, duration and cooldown. Unsupported shapes, unverified rates, unresolved stacks and conditional maximum rates are not silently accepted.

PPM is priced on base weapon speed per eligible landed hit. Extra attacks/seals add opportunities; periodic Consecration ticks are not weapon hits. Internal cooldowns use renewal-rate estimates. Queued extra attacks account for overwrites. Proc damage cannot recursively trigger itself. Bounded iterations resolve interactions with attacks, resources and stats.

On-use effects start ready in both benchmark outfits. Shared categories stagger uses; mutually exclusive buffs never coexist in fabricated overlap states. Temporary stats are evaluated as active/inactive states before outcomes are combined, preserving nonlinear caps and downtime crit exposure. Up to 64 combinations are evaluated; comparisons beyond that bound defer.

Stormhammer keeps the pinned observed 0.9 PPM rate and 70% successive bounces. A newer draft 1.0 PPM recount remains a research sensitivity case. Hand of Justice uses ordinary 1% and its two-second cooldown, not its Dwarf-only maximum.

## Survival and goal weights

Native armor effectiveness uses the selected enemy level and 75% ceiling. Defensive states have capped miss/dodge/parry/block/crit/crush tables. Crushing applies to +3 enemies. Holy Shield charges and Redoubt use active/inactive mixtures; blocks cannot remove more than a hit. Shieldsworn spell block, Improved RF, Iron Creed and estimated Fury absorbs affect damage taken.

The reference is 80% physical/20% magic, one attack per attacker every two seconds. Original snapshot HP anchors both outfits' raw hit size: 18% Balanced, 25% Survival, 10% Dungeon Threat. Native resistance informs generic magic damage; no boss-specific school is inferred.

The ratio is `survivalRatio^S × threatRatio^T × manaRatio^M`. Mana reserve has 5% after also limiting the rotation. Survival uses 80/15/5. Balanced gradually shifts from 60/35/5 toward 35/60/5 as permanent Defense and physical bulk improve. Dungeon Threat shifts from 35/60/5 toward 20/75/5. The worse permanent before/after readiness supplies common weights; temporary procs cannot certify immunity.

Balanced/Survival preserve established permanent crit immunity and the two-reference-crit bulk floor. Dungeon Threat allows explicit offensive trades. Lighter body armor remains opt-in. Two-handers, shield removal, permanent class restrictions and requirements above 60 are not endorsed. Future items retain today's stats, talents and learned ranks; their label is not a forecast of future gear or talent points.

## Sets and uncertainty

Current static/rotation breakpoints cover Deathbone, Soulforge, Lightforge, Imperial Plate and the three Justice sets. Deathbone's SP proc is quantified on gain and loss. Native current permanent bonuses are already included; only their swap delta is added.

Include set bonuses controls supported set stat and effect contributions. Unverified Soulforge/Lightforge procs, silence effects and unknown sets are not assigned invented values; they do not cancel the known-stat comparison. Missing coverage is tracked internally as `estimatedEffects`.

Unsupported effects are not numerically invented. The verdict and percentage use available item stats, current character data and supported effects. An unmodeled effect can change the practical result, so the percentage is an estimate; no third verdict is shown. Applied enchants are excluded. Positioning, exact enemy armor/resistance, proc luck, healer throughput, parry haste and cooldown decisions remain encounter-dependent.

Focused checks cover formulas, talents, mana, effects, shared-use exclusion, temporary Defense, sets, enchants, cap guards, broad real gear and the compact tooltip. Full tests retain native events, combat isolation and caching. Live text/combat behavior still needs client verification. See [sources](GEAR_SCORING_SOURCES.md).


### Equipment eligibility and conditional effects

The loot comparison checks unique-equipped constraints against the other occupied slots for each candidate swap. Both scoring modes share the same permanent weapon and armor eligibility rules. A confirmed empty slot can receive its first item. An unresolved occupied slot or a weapon awaiting its native speed is retried quietly.

The character score combines survival, threat and mana for the selected goal. Fury Judgement uses ranged hit. Generic hit improves both physical hit channels, while melee-only and ranged-only bonuses affect their own channel. Consecrated Ground scales other Holy damage with the time targets spend in active Consecration. Redoubt uses damaging incoming melee events, excluding avoidance and fully blocked damage. Ordinary resistance items use the same five-school average as the native resistance baseline. Shieldsworn's strike refund and the mana-limited strike rate are solved together for each evaluated loadout state.
