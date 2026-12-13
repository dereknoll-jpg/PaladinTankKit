# 1.2.1-dev — local changes

Promoted to 1.2.1 for publication on December 13, 2026. This file records the local development work; see RELEASE_NOTES.md and VALIDATION-1.2.1.md for the release.

- Opening `/ptk` now shows the embedded wardrobe first. Wardrobe and Collection lead the navigation; settings remain on their own pages.
- Added three pre-raid plans. With trained level-60 Defense, 5/5 Anticipation and 3/3 Precision: Budget 440 Defense / 5.3% hit; Hit-capped + AV 440 / 8.8%; All-in 441 / 8.0%. Budget avoids AH/Reals/AV; the hit plan avoids expensive BoE epics; All-in permits high gold and Blacksmithing investment. No crush-cap claim.
- Gold tooltip labels identify pre-raid goals. Collection membership never overrides the individual upgrade verdict.
- Shortened marker, timer, protection, DI and settings descriptions.
- Consecration now gains expected damage from spell critical chance in player-based gear comparisons.
- Added a source-pinned set audit, stat comparisons, acquisition requirements and formula review in `RAID_ENTRY_RESEARCH.md`. Farm time and gold totals are not invented from missing server data.

- Wardrobe is a child of Gear advice, with no separate drag/close surface. Gear Options share the section. /ptk wardrobe and the farm shortcut navigate there.
- Gear advice expands the addon settings panel to fit the wardrobe. Other pages restore the compact size. This does not change the game window or UI scale.
- Allow DI in raids is a separate opt-in. Raid preparation scans up to 40 slots, excludes self, and retains class, level, connection, role and preferred-recipient filters.
- Raid casts use qualified names and current raid/help/nodead conditions. Combat changes cannot rewrite protected actions. Leaving a raid invalidates its prepared membership conditions.
- Secure text remains bounded to 1,023 bytes. Large raids get a visible shortlist, prioritizing the preferred recipient and healers; Check recipients lists the actual prepared names and count. This is not unrestricted selection from every eligible member of a large raid.
- DI defaults on for new saved settings. Healer-only and preferred-only default off. Existing explicit true/false preferences are preserved. Raid support defaults off until enabled.
- Readiness reuses a roster identity map, invalidated on roster/name/connection changes. Secure casting still evaluates live membership and life independently.

Validation: Lua regression suite and reproducible set-total audit. Native casts and live in-game layout require client verification. No public release/tag was created for this work.
