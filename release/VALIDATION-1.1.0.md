# 1.1.0 validation — December 5, 2026

- All 1,448 Lua behavior assertions pass, plus Lua 5.1 parsing, TOC, binding, texture-header/alpha and non-Paladin isolation checks.
- Heavy Mithril tests verify split armor totals, no bonus double-count, conditional-armor exclusion, future-level keep recommendations and rejection of a weaker Plate replacement.
- Added exact level-35 screenshot regressions: Deep-Dweller's Grips and Oathbound Bracers are No by default; Risen Sentry's Links resolves flat +8 Defense and yields the expected Balanced comparison. Explicit lighter-armor opt-in, cloak exemption, Defense alias deduplication and partial-data retry are covered.
- Coverage includes profile-dependent verdicts, useful caps, HP conversion, talent weighting, full-rank Fury knowledge, weapon-speed parsing, native set IDs, marginal set bonuses, conservative proc preservation and optional legacy scoring.
- Farm-list coverage checks all 67 memberships, saved/manual progress, equipped/bag ownership, page/profile navigation, unknown item counts, combat deferral, disabled states and no scanning from animation ticks or closed settings.
- Aura tests cover all five choices, lower/equal/higher received ranks, hidden sources and setting changes. Prior Righteous Fury/Devotion warning and sound tests remain green.
- Visual tests run the real Lua presentation functions against the WoW mock: new materials, fixed mark-button coordinates during combat, one-shot arrival/expiry, absorb smoothing, reduced motion, effects/material/transition switches and middle-click restoration.
- The updated shipped TGA materials were inspected in the browser study on dark and bright backgrounds. This is a material approximation, not an in-game screenshot or a live combat test.
- Local build uses Core/TOC/package version 1.1.0. Packaging includes the new Lua modules and both new TGA textures. Core, TOC, archive and annotated release tag use the same version.
- Addon-only installation is backed up and file hashes are checked by scripts/install-local.ps1. SavedVariables, game bindings, display sizing and layout are not edited.

Still needed before public release: reload the local addon, visually check all settings pages and the icon treatment in the actual client, and test normal dungeon combat with concurrent timers and chosen-aura coverage.

- Future-level tests cover the exact level-39 Heavy Mithril example, worse future Plate, higher-level Mail, permanent class restrictions, unchanged character snapshots and Smart-mode independence.
