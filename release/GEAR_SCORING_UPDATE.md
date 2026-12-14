# Gear scoring development notes

Player-facing 1.2.3 release notes are in [RELEASE_NOTES.md](RELEASE_NOTES.md).

- Fixed unrelated statless or unresolved equipment suppressing all recommendations.
- Outfit and set scans now read item identities without requiring every equipped item's stats.
- Added working-getter fallbacks for shield value and spell costs.
- Added Maw of Min'loth's built-in lifesteal to shield comparisons.
- Compare raw gear: applied enchants and shield spikes do not influence item upgrade recommendations. Built-in procs still count.
- Removed effect-status text from recommendations. Known stats and supported effects produce a Yes/No result; pending data retries quietly.

- Added a talent-aware tank rotation with learned abilities, cooldowns, mana costs and refunds.
- Added sourced proc damage, chain damage, extra attacks, reactive damage, temporary stats, mana uses and absorbs.
- Compare the equipped outfit before and after a swap, including supported effects on unchanged items.
- Added shared item cooldowns and separate active/inactive states for temporary bonuses.
- Normalize enchanted links to their raw item stats before comparison.
- Fixed Consecration's first-four-target damage and SP scaling.
- Fixed Fury's dependence on landed swings and separated Holy Shield block damage from Shieldsworn's critical-capable strike.
- Added Reckoning attacks, Shieldsworn mana returns, Iron Creed protection, Holy-only hit and Vengeance.
- Added current Deathbone, Soulforge, Lightforge, Imperial Plate and Justice set breakpoints. Deathbone's proc is valued on gain and loss.
- Balanced gives threat more weight as permanent survival improves. Balanced and Survival preserve established crit immunity.
- Kept one Yes/No tooltip line and an estimated percentage for upgrades.
- Kept existing optional controls. No HUD icons were added.
- Added broad real-item, talent, proc, shared-cooldown, set, enchant and cap tests.

Percentages estimate the selected Protection goal. Unsupported effects and encounter utility are not assigned invented values.
