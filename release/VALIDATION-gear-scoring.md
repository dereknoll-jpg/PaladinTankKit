# Gear scoring test history

## Availability patch — local 1.2.3

- Full suite passed: 3,630 Lua assertions, including 20 live-tooltip availability regressions.
- The new regression first failed against 1.2.2 with a statless equipped libram and unrelated unresolved trinket; the corrected scan passes.
- The exact Optomatic Deflector versus Maw of Min'loth fixture produces one Yes/No line with built-in lifesteal valued. Applied shield spikes and enchants are excluded on both sides, per the requested raw-item policy.
- 615 real-item comparisons across three talent builds and all 81 supported registry effects pass.
- Native shield getter fallback, spell-ID/name/legacy cost fallback, quiet bounded retries and duplicate-line guards pass.
- Raw-item checks confirm that permanent enchant stats, applied weapon procs and shield spikes do not affect comparisons or create uncertainty warnings. Built-in procs remain included.
- Shinkicker Boots versus Silvered Bronze Boots returns Yes in the declared Balanced fixture (+0.390% overall Protection at the fixture's 4,800 HP/5,000 armor). This is a test result, not a live character read.
- A false effect-coverage flag cannot cancel the boot comparison. Player-facing gear advice contains only Yes/No; coverage estimates remain internal.
- Release was paused while these fixes were tested. Final publishing validation is in [VALIDATION-1.2.3.md](VALIDATION-1.2.3.md).

## Initial scoring preview

December 14, 2026. Unreleased development build based on 1.2.1; no release tag or public upload.

The local preview was subsequently labeled **1.2.2** in the TOC, runtime and package metadata. The initial installation retained 1.2.1; this metadata correction identifies the new scoring build after reload. No scoring code changed during the version correction.

- Full `npm test`: passed, 3,494 Lua assertions plus source syntax, TOC/bindings, assets and raid-entry checks.
- New rotation/effect suite: 1,254 checks, including 612 comparisons of 204 real Forever items across three talent builds.
- Registry-wide numerical checks cover all 80 structurally supported item-effect records. Unsupported effects remain explicit; this is not a claim of universal proc coverage.
- Current talent, learned-rank, cooldown, mana, Holy-only hit, block, absorb, Reckoning and Vengeance checks passed.
- Proc opportunity math, bounce falloff, extra-attack seal interactions, shared-use exclusion, temporary Defense downtime, set breakpoints, native enchant inclusion/exclusion and cap guards passed.
- Existing timer, middle-click hiding, HUD position, marking, DI, protection, wardrobe and non-Paladin isolation suites passed.
- Historical audit harness now loads the actual 1.2.1 Git tag; its original proc-omission reproduction still passes independently of the corrected working tree.
- Preview archive: `dist/PaladinTankKit-gear-scoring-preview.zip`; all 54 files verified byte-for-byte against addon source.
- Installed and hash-verified in `C:\World of Warcraft\_forever_\Interface\AddOns\PaladinTankKit`.
- Previous install backed up to `backups/before-1.0-20261214-135620`.

WoW was open during installation. The new code requires `/reload`. Native live tooltip returns and combat outcomes have not been exercised in the game during this update. No UI layout or display sizing was changed.
Preview SHA-256: 55938419A64CA9C8BA2AFC490E1002A87EFE099B7201E332FA6F21B5FD633059
