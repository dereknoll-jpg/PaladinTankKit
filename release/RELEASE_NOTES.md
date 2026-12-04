# Paladin TankKit 1.0.8

- Added a single, balanced Protection item score using weighted defensive and Holy-threat stats.
- Item tooltips show just **Protection: Yes - +X% upgrade** or **Protection: No upgrade**. The percentage is the relative improvement over the equipped item's weighted score, not predicted DPS, threat or survivability.
- Rings/trinkets give one answer, naming the equipped slot to replace only when beneficial. Equal-score items and downgrades show No without a negative percentage.
- Removed the separate AoE/aggro/tankiness rows, stat-change lists, warnings, expanded Shift display and old verbose-display switches.
- Fixed broad incomplete-data rejection of ordinary items with equip/use spells or no required-level field. The model scores readable static stats; unmodeled effects are not simulated. Genuinely missing/secret core data is retried without showing a false verdict or an incomplete-data block.
- Kept useful hit/expertise weighting, native level conversions, shield/weapon setup and wearability guards, item caching and no automatic equips.
- Supported boss plans open visibly on selection by default. Share party explicitly posts to PARTY, never automatically, with existing rate limits and private previews preserved.

Exact weights and percentage calculations are documented in PaladinTankKit/GEAR_MODEL.md. All 1,112 automated checks pass, including 44 one-line gear/scoring cases and 17 boss-plan discovery/sharing cases. The recommendation is a static item-score comparison; special effects and actual combat performance are not simulated.
