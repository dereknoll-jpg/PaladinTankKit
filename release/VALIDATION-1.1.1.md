# 1.1.1 validation — December 5, 2026

- 1,810 Lua assertions pass, including 362 new player-based gear checks. Lua 5.1 syntax, TOC loading, bindings, texture checks and non-Paladin isolation pass.
- New coverage tests native character snapshots, health/armor sensitivity, shield strength and saturation, no-shield behavior, attack-table saturation, capped hit/Expertise, Defense crit reduction, native talent ranks and replacement-only multipliers.
- Spirit tests check the 50-point breakpoint, normal versus casting regeneration, Reverence, native regeneration modifiers, public-rate fallback, MP5 and mana pool changes.
- Comparisons cover all three goals, levels 10/20/39/40/60, four health totals and four armor totals. Isolated HP and regeneration checks use independently calculated expected results. No new test forces the chest screenshot's verdict.
- Tests preserve optional lighter-armor safeguards, set breakpoints, future gear, missing-data retries, secret-value guards and combat deferral. Actual tooltip hooks still produce one Yes/percentage or No line.
- The prior exact fixed-score fixtures run separately against the archived evaluator. Their percentages do not constrain the new default.
- Relevant events invalidate snapshots without querying the player. Tooltip requests share the short-lived snapshot. No background stat polling or new HUD icons were added.
- Core, TOC, package metadata and archive identify version 1.1.1. The annotated release tag is PaladinTankKit-1.1.1.zip.
- All 44 archive files were checked against source hashes. Local installation is backed up and verified; saved settings and the game layout are not edited.

Still required: live client verification of native returned spell text and real loot comparisons after /reload. This model uses declared reference-encounter assumptions and a limited offensive proxy; it is not a complete rotation or encounter simulator. See PaladinTankKit/GEAR_CHARACTER_MODEL.md for formulas, sources and exclusions.
