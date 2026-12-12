# 1.2.0 validation — December 12, 2026

- All 2,280 Lua assertions pass, including 75 DI checks, 82 wardrobe checks and five backend call-count checks. Syntax, TOC, bindings, texture headers and class isolation also pass.
- DI checks cover living/dead combinations, eligible classes and levels, roster reorder, departed and same-short-name members, solo/raid/self exclusions, preferred/healer-only options, cooldown/usability failures, restricted data and deferred secure configuration.
- Native parser validation fails closed; the no-cast diagnostic is available in settings. No actual DI cast or character sacrifice was performed by these tests.
- Wardrobe coverage includes every selected-profile slot, native item tooltips, shared ownership reads, model/effects controls, combat snapshots and closed-window scan suppression.
- Gear checks retain the existing broad level/HP/armor cases and add specialized crit isolation and relative Holy-threat weighting. Calculations remain reference estimates.
- The archive is PaladinTankKit-1.2.0.zip. Core, TOC and package metadata use 1.2.0. The sole annotated release tag uses the archive name and carries release/RELEASE_NOTES.md verbatim.
- The earlier audit and development notes remain as dated evidence. Live DI hardware-action behavior and wardrobe framing remain unverified, as disclosed in the release notes.
