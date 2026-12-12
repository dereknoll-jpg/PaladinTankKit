# Backend and Protection gear audit

December 11, 2026 audit of build 1.2.0-dev, based on released 1.1.2. Promoted to 1.2.0 with publication authorized December 12, 2026. The live-validation limits recorded below remain applicable.

## Scope

Reviewed runtime paths for bootstrap/event dispatch, saved settings, HUD positioning, spell/cast correlation, shared aura reads, protection estimates, reminders, marking, encounter notes, rendering, item parsing, character projections, set bonuses, BiS membership/ownership and settings. New rescue and wardrobe paths are included. Dungeon strategy content and the existing guide-listed BiS catalog were not re-certified as new encounter or item research.

## Corrected gear findings

1. Spell-only critical chance could be parsed as unified crit and increase both melee and spell output. Parsing and projections now retain separate melee/spell crit channels; healing-only crit is excluded from the offensive model. The optional legacy evaluator retains a declared fixed utility score for specialized crit.
2. The throughput proxy omitted Righteous Fury's extra Holy-threat weighting relative to white damage. It now applies 1.9 to the Holy components once RF is learned, assuming normal tank use. RF's global 1.8 multiplier cancels in the before/after ratio; its relative Holy multiplier does not.
3. Holy Shield's separate 20% threat bonus was missing from its modeled contribution. It now uses a 1.2 multiplier.
4. Each regeneration snapshot called the normal/casting APIs separately for each return field. Both fields now use one result from each API, avoiding duplicate work and mismatched reads.

Independent regression checks cover specialized crit isolation, parsing, Holy-versus-white weighting and unchanged isolated HP/Spirit formulas. The tooltip remains one Yes/positive percentage or No line. Existing armor-type, future-level, set and secret-data safeguards remain covered.

## Backend changes and evidence

- Settings animate only controls belonging to the visible settings page. The call-count check observes five knob-position updates on Gear advice rather than updating controls from every page; hidden settings do no control work.
- A HUD render resolves its boss note once and shares that result with the notes renderer. Event responsiveness is retained; no stale cross-frame note cache was added.
- Completed item reads are no longer discarded on every unrelated GET_ITEM_INFO_RECEIVED notification. Pending reads remain uncached and retry; equipment/level/talent transitions still invalidate the appropriate caches.
- Farm list and wardrobe share an equipped/owned snapshot, with counts limited to the selected profile. Equipment, bags, bank closure, world entry and combat exit invalidate it. Incomplete count reads can retry. Opening the wardrobe after the farm page performs no additional inventory reads in the fixture.
- Closed wardrobe/settings pages do not start inventory scans. Animation callbacks do not query inventory. Relevant asynchronous item metadata arrivals repaint only an open wardrobe containing that item.
- Optional DI readiness samples at most four party identities per .2-second interval, reusing the result between renders. It never rebuilds protected actions in combat. New button creation requested during combat is deferred.
- No spellbook-wide or combat-log polling was added. The existing bounded shared aura scan and adaptive fallback cadence remain; merging it with public gear snapshots would risk using combat-restricted data incorrectly.

These are verified reductions in calls/work, not a measured claim about CPU milliseconds, frame rate or memory saved. Live profiling still requires the game.

## DI design and constraints

DecursiveForever prepares unit-specific secure spell attributes outside combat; its source does not provide unrestricted Lua retargeting while fighting. PTK independently prepares a named-recipient secure macro, not copied Decursive implementation code. It uses explicit party/help/nodead conditions, a solo/raid/dead-player stop, no unconditional cast branch and no current-target fallback. Qualified names prevent a party-slot reorder from selecting a different class. The native condition parser must validate the prepared result and must reject self as a party recipient; otherwise DI remains unarmed.

Allowed classes/earliest training levels are Priest 10, Paladin 12, Shaman 12 and Forever Druid 12. Healers are ordered first by default. Healer-only, a preferred recipient and preferred-only are optional. This verifies class/level eligibility, not another player's trained spellbook: WoW does not expose that training here. Choose a trusted preferred recipient if confirmation is needed. Pets, self, unknown identity/class/level and offline precombat members are excluded.

Secure conditions re-evaluate life and party membership when pressed. Dead/departed recipients cannot become an unrelated-target cast. New members wait for a precombat list refresh. Range, line of sight, reagent requirements and cooldown remain native spell checks. There is no secure in-range fallback conditional: an earlier living recipient who is offline or out of range can make the click fail rather than advance to a later member. The display avoids promising a later recipient in that situation. This limitation must not be advertised as unrestricted smart selection.

The dedicated Check recipients button validates the current native parser/allowlist without casting. Changes to DI's secure configuration/visibility require leaving combat. The feature is off by default; it has a fixed right-side SOS button and a keybinding entry. No bindings are assigned automatically, no party chat is sent and no cast occurs without a hardware action.

## Wardrobe

The optional farm feature opens a separate character window through /ptk wardrobe or the farm page. It contains 17 equipment positions, a native player model with an off switch, profile goals, item artwork, sources, current equipment on hover and the shared collected checklist. Gold means guide membership, never an automatic equip verdict. Opening it in combat uses existing snapshots and defers character/inventory reads. Effects, State transitions and Reduced Motion govern its entrance/hover effects.

## Remaining limits

- The gear score remains a reference-encounter estimate, not a full rotation simulator. Judgements, Holy Strike, Exorcism, glancing blows, arbitrary proc/set uptime, school-specific encounters and healer throughput remain outside the calculation. No universal exact upgrade percentage is claimed.
- Current native spell descriptions and long-duration buffs anchor the snapshot. Temporary effects can influence it; short Holy Shield/Redoubt comparisons remain deferred rather than treated as permanent. Specialized English tooltip fallbacks remain locale-limited.
- Legacy automatic-marking code remains for archived behavior/tests; normal play stays in assisted mode. Removing that code is a separate compatibility cleanup, not a runtime performance fix.
- Live DI hardware-action behavior, client parser compatibility, visual wardrobe/model framing and actual performance require in-game validation. WoW was not running during this work. No real DI cast or character sacrifice was performed.

## Sources

- [DecursiveForever source](https://github.com/milestorme/DecursiveForever/blob/main/Main.lua): secure spell/unit setup and out-of-combat configuration. Reviewed for design; no source code copied.
- [DI](https://www.wowhead.com/forever/spell=19752/divine-intervention), [Druid Revive](https://www.wowhead.com/forever/spell=437138/revive), [Paladin Redemption](https://www.wowhead.com/forever/spell=7328/redemption), [Shaman Ancestral Spirit](https://www.wowhead.com/forever/spell=2008/ancestral-spirit): Forever spell scope.
- [Righteous Fury](https://www.wowhead.com/forever/spell=25780/righteous-fury) and [Holy Shield implementation](https://github.com/wowsims/forever/blob/master/sim/paladin/holy_shield.go): relative threat corrections. The simulator is a community implementation, not a Blizzard guarantee.

Validation: 2,280 Lua assertions, including 75 DI checks, 82 wardrobe checks and five backend call-count checks. Lua 5.1 syntax, TOC loading, bindings, artwork headers, class isolation and existing combat/HUD regressions are checked separately by the same suite.
