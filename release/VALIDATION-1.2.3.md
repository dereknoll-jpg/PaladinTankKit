# Release validation: 1.2.3

December 14, 2026. Release baseline: published 1.2.1 (`06064ccc4f48a871fd7017b8266a6431e0b315f4`). The local 1.2.2 and intermediate 1.2.3 builds were not published separately. Notes combine all changes since that baseline.

- Final code passed the full test suite: 3,630 Lua assertions, syntax, TOC/bindings, assets and raid-entry checks.
- Included 615 real-item comparisons across three talent builds, registry-wide checks for 81 supported item effects, and 20 availability/tooltip regressions.
- Shinkicker Boots versus Silvered Bronze Boots returns Yes in the declared Balanced fixture; a coverage flag cannot cancel the stat comparison.
- Optomatic Deflector versus Maw of Min'loth retains built-in lifesteal while excluding applied shield spikes.
- Permanent enchant stats and applied enchant procs do not affect raw-item comparisons.
- Gear tooltips show Yes with an estimated positive percentage or No. Coverage details stay internal; missing native data receives bounded quiet retries.
- Runtime, TOC, package and lockfile versions are 1.2.3.
- Release archive and annotated tag use `PaladinTankKit-1.2.3.zip`.
- `.pkgmeta` uses `release/RELEASE_NOTES.md` as the CurseForge changelog and excludes development/research files from the packaged addon.

Native live comparisons have not been independently re-measured against combat logs. CurseForge builds, processing and approval occur after GitHub receives the release tag.
