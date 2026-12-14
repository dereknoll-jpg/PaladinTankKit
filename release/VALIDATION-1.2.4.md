# Release validation — 1.2.4

December 14, 2026. Baseline: published 1.2.3 (`0baa1e3f7d2ed6289eb441a57cbf2b3c15b2dbdb`).

- User approved the locally installed 1.2.4-preview.1 wardrobe before release preparation. Finalization changes version metadata and release documentation, not the tested wardrobe behavior.
- Full `npm test` passed: 3,665 Lua assertions, including 31 enhancement/cap checks and 615 real-item comparisons across three talent builds. Lua 5.1 syntax, TOC, bindings, assets, existing timer/DI safeguards and class isolation passed.
- `node scripts/audit-wardrobe.cjs --write` passed: item IDs, slot placement, plate/one-hand/shield requirements, enhancement effects/slots, permanent set bonuses, talent assumptions, Defense/hit totals, unique categories, AV requirements and increased permanent health.
- Runtime, TOC, package and lockfile agree on version 1.2.4. Current release notes and the versioned notes are identical.
- `dist/PaladinTankKit-1.2.4.zip` contains exactly 55 addon files under the PaladinTankKit folder. Each archive entry was SHA256-compared with its source file.
- Package SHA256: `6796B349E6E64993834FD45BD302EAD8DDCE6752B299506C8D0177053F3822B9`.
- Final addon installed to `C:\World of Warcraft\_forever_\Interface\AddOns\PaladinTankKit`; installer verified all installed source files. Earlier installs remain under the local ignored backups folder.
- No changes to the gear scoring engine, raw-item enchant policy, HUD tracker count or protected actions in this release.

## Publication configuration

Annotated tag: `PaladinTankKit-1.2.4.zip`, with the complete release notes retained using `--cleanup=verbatim`. The existing CurseForge integration uses this tag as the displayed release name. `.pkgmeta` retains the working addon-folder mapping and Markdown changelog path. Unrelated old screenshot files, local backups, downloaded source data and dependencies are excluded.
