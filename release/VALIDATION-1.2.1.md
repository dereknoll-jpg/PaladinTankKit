# 1.2.1 validation — December 13, 2026

- `npm test` passes all 2,240 Lua assertions, Lua 5.1 syntax checks, TOC/binding checks and Paladin-only initialization checks.
- The source-pinned set audit runs with the suite and independently verifies all three runtime item lists, displayed Defense/hit totals, item counts, unique-equipped categories and affordable-plan epic restrictions. Level-62/63 crit-reference tests pass.
- Core, TOC, package metadata and the archive identify 1.2.1. Full notes in RELEASE_NOTES.md match the versioned NOTES-1.2.1.md.
- The archive is `PaladinTankKit-1.2.1.zip`. All 48 packaged files were compared byte-for-byte with source by SHA-256. Archive SHA-256: `6EA1C6101E1B3D442362A5319763E910C48299D6F240230E6269F2A710174D42`.
- CurseForge packaging excludes the development research folder. Its manual changelog uses RELEASE_NOTES.md. The sole annotated tag is `PaladinTankKit-1.2.1.zip`, carrying those notes verbatim under the established display-name convention.
- The local installer now targets `C:\World of Warcraft\_forever_\Interface\AddOns\PaladinTankKit`, as requested after the game drive move. Installation backs up the existing addon, copies addon files only, and verifies source hashes. It does not modify saved settings or game display settings.
- Native DI casts and the final live-client layout have not been independently verified. Offline assertions do not replace native-client tests. The analytical gear model is not a full proc/rotation/crushing-blow simulation; research limitations are documented in RAID_ENTRY_RESEARCH.md.
- Older untracked 1.0.5 screenshots and media are not part of this release commit or the addon package.
