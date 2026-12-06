# Paladin TankKit 1.1.1

## Player-based gear recommendations

- Replaced default fixed item weights with before-and-after calculations using the player's current health, armor, primary stats, shield block value, avoidance, weapon damage and talents.
- Balanced, Survival and Dungeon Threat now compare modeled survival, offensive throughput and mana availability for the selected goal.
- Added Spirit, permanent MP5, maximum mana and Reverence to regeneration calculations. Spirit comparisons account for its regeneration breakpoint and the difference between casting and recovery.
- Added shield-dependent block mitigation and Shield Specialization's block value and mana returns. Block mitigation cannot exceed the incoming hit, and mana returns account for the internal cooldown.
- Applied native armor effectiveness, current hit and Expertise limits, and Defense's effect on avoidance and critical-hit exposure.
- Applied Divine Strength, Divine Intellect, Toughness and Kings to replacement stat differences without multiplying existing character bonuses again.
- Updated Deathbone and Soulforge handling to apply static set-bonus changes to the projected character. Optional set protection preserves existing proc and resistance breakpoints.

## Tooltips and item data

- Kept recommendations to one line: Protection: Yes - +X% upgrade, or Protection: No upgrade.
- Upgrade percentages now estimate the change to the character for the selected goal under a reference encounter. They no longer compare isolated item scores and are not exact combat-performance predictions.
- Kept future-level upgrade recommendations, replacement-slot labels for rings and trinkets, and the optional safeguard against lighter body armor.
- Added Spirit, MP5, shield block-value and displayed weapon-DPS parsing, including separate shield block bonuses.
- Missing or restricted required data retries without reporting a false No. Short-lived Holy Shield and Redoubt block buffs defer comparisons until they expire.

## Settings and efficiency

- Renamed Smart comparisons to Player-based comparisons. Disabling it restores legacy fixed-weight scoring.
- Kept character reads on demand outside combat. Relevant stat, aura, rating, equipment and talent changes invalidate the cached snapshot without starting background scans.
- Added calculation documentation covering encounter assumptions, supported effects and exclusions.

Validation: 1,810 automated assertions pass, including 362 player-based gear checks, plus Lua syntax, addon loading, binding and texture checks.
