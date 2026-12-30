# 3.0.3

- **Player defensive button.** The opt-in button starts with Divine Protection and switches to the highest trained Divine Shield rank as soon as you learn it. Left-click casts the displayed spell. Right-click cancels that spell's buff.
- **Purify / Cleanse button.** The opt-in button upgrades to Cleanse when trained. It supports friendly unit frames, including party and raid cards when group emergency buttons are enabled.
- **Cleaner raid and solo layouts.** The 20- and 40-player raid movement headers are hidden while locked or in combat. Divine Intervention appears on the HUD when grouped.
- **Settings transfer.** Both new buttons are off by default. Older settings strings still import.

Built for WoW Forever 1.60.1.

# 3.0.2

- **Action bars in combat.** Fixed an issue that could make skinned action bars disappear or stop updating when a fight started. The skin uses separate overlays and leaves Blizzard's button visibility alone during normal reloads.
- **Player-frame dispels in combat.** Cleanse mode uses Blizzard's aura display so removable debuffs such as Faerie Fire can appear while fighting. The inline icons leave the player frame available for Clique.
- **Aura and XP updates.** Improved party and raid debuff refreshes and kept the XP skin from editing Blizzard's XP frame during combat.
- **Settings transfer.** Kept the optional action-bar visibility settings consistent when importing or applying the starter layout.

Built for WoW Forever 1.60.1.

# 3.0.1

- **Settings import and export.** Open **/ptk → Settings transfer** to copy a settings string. It includes TankKit preferences, bar visibility, skins, and saved positions for unit frames, action bars, and the XP track. Paste it on another character and choose **Import and reload**.
- **New starter layout.** Fresh profiles use the tested TankKit preset, with skinned action bars, armor artwork, Solo, Party, and Raid frames, the Five-Second Rule, and saved HUD and frame positions. Existing profiles keep their saved settings.

Built for WoW Forever 1.60.1.

# 3.0.0

Built for WoW Forever 1.60.1. Type `/ptk` to get started.

## Unit frames

- Use **Preview and position** to switch between Solo, Party, Raid 20, and Raid 40 on screen. Drag sample cards, move the linked party row or raid grid together, and use grid snap or reset the active layout. You can open or hide Settings while the preview stays active. Positions save when you drop.
- Player, Target, Target of Target, Party, and Raid frames use layered gold bevels, dark metal nameplates, and clasps on the larger cards. The side bevels meet the card body cleanly. Armor artwork can be turned off in Unit frames settings.
- Raid borders use quieter gold trim. The raid member you target gets a brighter edge, and the raid preview shows an example. Live frames continue to support Clique and its existing click-cast bindings.

## Action bars

- Opt in with **/ptk → Action bars → Skin WoW action bars**. The skin starts from your current WoW layout, restyles all eight action bars and the Paladin Aura Bar, and brings the character menu, keyring and bags into the same design. Native keybinds, cooldown numbers, charges, macros and button glows still work.
- The optional armor backplate fits around nearby rows. The forged endcaps pair the original TankKit hammer with a gold sword on the matching shield. The endcaps follow WoW's gryphon visibility setting. The Aura Bar highlights your active aura.
- **Unlock all bars** or use `/ptk bars` to move the bars and XP track in one view. Show hidden bars in preview, snap to the grid, and snap nearby bar edges or stack rows. You can adjust button count, columns, size, spacing, and opacity for each bar, or reset a bar to its WoW layout. XP has its own position reset.
- Set keybind labels, macro names, and empty sockets across all skinned bars from the Artwork tab. Action-page arrows remain available unless you lock manual paging, which also blocks its shortcuts.

## Experience and combat fixes

- The XP rail has rounded, riveted ends, a blackened metal track, bright gold earned XP, and a darker translucent gold rested segment. It shows the actual progress in 20 bubbles. Hover for totals, percentage and rested reserve.
- Bars with default positions or legacy visibility settings matching WoW stay in their native layout. TankKit defers native button art changes during combat. This fixes the reported combat regression where native cooldowns and Aura Bar buttons stopped updating.
- Moving the Aura Bar keeps the original spacing between its buttons when the layout refreshes.

# 2.0.2

- A red PvP wax seal appears on your player frame while WoW has you flagged.
- Party, Target, and Target of Target show unit levels. Elites get a distinct border, and high-level bosses show **62+**. Last names are on by default and can be hidden in **Unit Frames → Solo**.
- Hover over a unit frame to see level, race, and class above health and mana when available.
- Target and Target of Target put names on the left and levels on the right. The row centers below the health bar when there is no mana bar.

# 2.0.1

- Player, target, target-of-target, and party frames now show the role assigned in your group. Tanks get a shield, healers a cross, and damage dealers a sword. Paladin tanks get the TankKit crest.

# 2.0.0

- **Unit frames.** Enable Player, Target, Target of Target, Party, and 20- and 40-player Raid frames under **/ptk → Unit frames**. The custom frames support Clique.
- **Group layouts.** Preview both raid sizes solo and save their scale and positions separately. Sort by role and spot leaders, assistants, and downed players. Move Party frames as a linked row or place cards individually. TankKit frames support grid snapping.
- **Auras and emergency spells.** Filter buffs, including Paladin buffs for Party and Raid, and choose which debuffs to show. Optional quick buttons for Blessing of Protection, Blessing of Freedom, and Lay on Hands show their cooldowns.
- **Combat readouts.** See incoming healing and pending mana costs on the bars. The optional Five-Second Rule bar shows the mana-regeneration window. Target and Target of Target have styled cast bars, and the Player cast bar keeps its original position.
- **Appearance.** Refreshed Settings with Solo, Party, Raid, and Auras tabs. Unit frames have a new class palette and optional aged-gold artwork. The HUD fades while idle with unit frames enabled.

Built for **WoW Forever 1.60.1**.

# 1.2.6

- Gear tooltips now show how much better the piece is for Protection. Upgrades get a second line with the estimated gain for your whole setup.
- The comparison still uses your stats, talents, and equipped gear, including supported procs, set bonuses, and cap checks.
- Downgrades show **No upgrade**. Future upgrades still show the level you can equip them.

# 1.2.5

- Gear advice now checks weapon requirements and unique-equipped limits. Empty slots can get recommendations, and tooltips recover when item stats or weapon speed load late.
- Corrected ranged hit for Fury Judgement, Consecrated Ground uptime, Redoubt triggers, resistance scoring and Shieldsworn mana refunds.
- Added four HUD preview scenes under **Appearance**, including Crowded timers and Expiring effects. Timeline labels now sit clear of the countdowns.
- Low Bulwark absorb is easier to spot with a steady amber edge. Divine Intervention slots into the right end of the bar with a clear ready or unavailable label.
- Wardrobe rows wrap long names and show collection progress by gear category. Boss notes put the action first.
- Fixed Skull, X and DI click handling. TankKit now waits for combat to end if loaded mid-fight and skips unnecessary timer refreshes from other players’ casts.

# 1.2.4

- Revised the **Dungeon budget**, **Pre-raid + AV** and **All-in** wardrobe sets with more Stamina and effective health, while checking threat, mana and set bonuses.
- The dungeon plan now targets **435 Defense against level-62 enemies**. Raid-entry plans target **440 Defense and at least 8% melee hit**.
- Added **Show enchants** inside the wardrobe for slot-by-slot recommendations and bonuses. Use **Show gear** to return to your collection checklist.
- Marked the Defense enchants needed for each plan. Totals now show **Defense before enchants**, alongside the required **300 trained Defense, 5/5 Anticipation and 3/3 Precision at level 60**.
- Updated gold gear-goal highlights, item sources and the plans' reputation and currency requirements.

# 1.2.3

Includes all updates since 1.2.1.

- **Rebuilt Protection gear advice** around your current stats, talents, shield and tanking abilities, including damage, threat, survival and mana use.
- **Balanced now gives threat more weight as survival improves.** Survival and Dungeon Threat remain available for different priorities.
- **Better item-effect comparisons:** supported built-in procs, extra attacks, temporary bonuses, item uses and set bonuses now contribute to recommendations.
- **Raw gear comparisons:** applied enchants and shield spikes no longer make an equipped item beat an otherwise better unenchanted drop. Built-in effects still count.
- **Simple Yes/No tooltips:** upgrades show an estimated percentage. Removed effect-status warnings and fixed ordinary gear being blocked from comparison.
- **Fixed missing recommendations** caused by unrelated equipped items, including statless librams. Item data retries quietly without adding tooltip clutter.
- **Corrected ability contributions** from Consecration, seals, Holy Strike and Holy Shield, including talent bonuses, mana returns and extra attacks.
- **Expanded set support** for Deathbone, Soulforge, Lightforge, Imperial Plate and Justice gear, including gained and lost bonuses.
- Kept existing controls optional and added no extra HUD icons.

Upgrade percentages estimate the overall improvement for your selected goal. Effects without a supported calculation are not given invented bonuses.

# 1.2.1

- Wardrobe opens first, with settings on separate pages.
- Added Budget, Hit-capped + AV and All-in pre-raid plans with audited Defense/hit totals and optional gold goal labels.
- Added a reproducible set audit and documented the stat, cost and acquisition tradeoffs.
- Added Consecration spell crit to player-based gear comparisons.
- Shortened HUD tooltips and settings descriptions.
- Embedded the wardrobe in Gear advice, with Wardrobe and Options views.
- Added optional raid DI with named living-raid-member conditions and an explicit bounded shortlist for large raids.
- Enabled DI by default for new settings; existing choices remain saved. Healer-only and preferred-only restrictions stay off by default.
- Cached recipient identities between roster changes to avoid repeatedly scanning a full raid during rendering.

# 1.2.0

- Added optional secure DI rescue with a fixed SOS button, original artwork and keybinding.
- Added precombat party recipients, preferred/healer-only modes and a no-cast native recipient check.
- Added a character-screen BiS wardrobe with profile goals, sources, equipment details and shared collection progress.
- Separated spell/melee critical chance and corrected Righteous Fury and Holy Shield threat contributions in gear comparisons.
- Shared farm/wardrobe ownership snapshots and removed duplicate regeneration/boss-note reads.
- Limited settings animation to the visible page and retained complete gear caches across unrelated item arrivals.

# 1.1.2

- Fixed the HUD jumping after combat when moved at a non-default scale.
- Saved new HUD positions independently of HUD scale and preserved existing saved positions.
- Stopped reapplying the HUD anchor after every fight unless a layout change is pending.
- Fixed interrupted drags losing their position when combat starts or the HUD is locked.

# 1.1.1

- Replaced default fixed gear weights with before/after calculations using current player stats, shield block value, weapon damage and talents.
- Added Spirit, MP5, mana pool and Reverence regeneration to gear comparisons.
- Added capped block mitigation, Shield Specialization mana returns and native armor effectiveness.
- Applied talent bonuses to replacement stats without multiplying existing character bonuses again.
- Changed upgrade percentages to the estimated character improvement for the selected goal.
- Kept one Yes/No tooltip line, future-level recommendations and optional legacy scoring.
- Added Spirit/MP5 item parsing and separate shield block-value parsing.
- Kept character reads on demand outside combat; relevant stat and aura events invalidate cached comparisons.

# 1.1.0

## Gear advice

- Added Balanced, Survival and Dungeon Threat profiles.
- Higher-level gear now shows as an upgrade before it can be equipped. The tooltip includes the required level: Protection: Yes - +22.8% upgrade at level 40.
- Added an optional safeguard against replacing heavier body armor with Mail, Leather or Cloth. Lighter armor swaps are off by default. Cloaks and jewelry are unaffected.
- Fixed separate bonus armor being missed or counted twice, including Heavy Mithril Gauntlet.
- Fixed flat Defense bonuses on items such as Risen Sentry's Links when rating conversion data is unavailable.
- Incomplete item reads now retry instead of remaining cached.
- Added level, talent and Fury weapon-speed weighting, useful hit/Expertise/Defense limits, and the current health-per-Stamina conversion.
- Added Deathbone and Soulforge set handling. Static bonuses are included in comparisons; an optional safeguard preserves existing proc bonuses without estimating their uptime.
- Upgrade percentages compare weighted item scores: (new score - equipped score) / equipped score x 100.

## BiS gear

- Added gold pre-raid BiS labels for Farm Only, Realistic, Tier 0.5 and Max Threat & Damage setups.
- Added a personal farm checklist with item sources, saved checkmarks and ownership updates while the page is open.
- BiS labels, the checklist and gear recommendations have separate switches.

## Tank reminders and appearance

- Added preferred Devotion, Retribution, Fire Resistance, Frost Resistance and Shadow Resistance aura settings. Equal or higher-rank coverage from another group Paladin prevents duplicate reminders.
- Added optional metal icon rims, recessed edges, warm lighting and a fixed Skull/X mount.
- Updated protection icons with arrival sweeps, a single expiration pulse and smooth readable absorb depletion.
- Added separate material and animation controls. Reduced Motion, effects-off and middle-click hiding remain supported.
- Added Gear advice and BiS farm list settings. The existing five sliding timer types and fixed protection row are unchanged.

# 1.0.8

- Added a single, balanced Protection item score using weighted defensive and Holy-threat stats.
- Item tooltips show just **Protection: Yes - +X% upgrade** or **Protection: No upgrade**. The percentage is the relative improvement over the equipped item's weighted score, not predicted DPS, threat or survivability.
- Rings/trinkets give one answer, naming the equipped slot to replace only when beneficial. Equal-score items and downgrades show No without a negative percentage.
- Removed the separate AoE/aggro/tankiness rows, stat-change lists, warnings, expanded Shift display and old verbose-display switches.
- Fixed broad incomplete-data rejection of ordinary items with equip/use spells or no required-level field. The model scores readable static stats; unmodeled effects are not simulated. Genuinely missing/secret core data is retried without showing a false verdict or an incomplete-data block.
- Kept useful hit/expertise weighting, native level conversions, shield/weapon setup and wearability guards, item caching and no automatic equips.
- Supported boss plans open visibly on selection by default. Share party explicitly posts to PARTY, never automatically, with existing rate limits and private previews preserved.

Exact weights and percentage calculations are documented in PaladinTankKit/GEAR_MODEL.md. All 1,112 automated checks pass, including 44 one-line gear/scoring cases and 17 boss-plan discovery/sharing cases. The recommendation is a static item-score comparison; special effects and actual combat performance are not simulated.

# 1.0.7

- Fixed upper protection icons failing to start when the first ability use occurs during combat and WoW hides the buff's numeric timing.
- Added bounded, labeled confirmed-cast estimates for active Templar's Bulwark and its separate Forbearance timer. Readable player-buff timing immediately replaces estimates; readable removal/depletion clears them.
- Added the same combat-start support for Iron Creed and Shieldsworn across all eight verified Holy Strike ranks. Estimates require cached learned talents and the relevant last-confirmed Fury/shield conditions. Random proc notifications and failed or unconfirmed requests cannot start protection.
- Added Forbearance estimates for confirmed self-immunity casts and proven self-targeted Blessing of Protection. Casting Blessing on somebody else, an unknown target or a same-name character on another realm cannot start your lockout timer.
- Retained observed durations when available, with verified duration references and cached Sacred Duty ranks for fallback. Observed Forbearance duration is not reused across a known talent-rank change.
- Added a short application/refresh handoff so an old aura snapshot cannot immediately undo a new confirmed cast. Scans and target changes never restart timers, and recovering a long cooldown never invents an active shield.
- Kept absorb strength and expiration emphasis dependent on real readable data. An estimated Bulwark timer never generates an absorb fill; the ~ prefix distinguishes estimates and remembered timing.
- Preserved independent timers, middle-click hiding/restoration, full-colour artwork, the existing fixed layout and assisted marking.

**Validation:** reproduced the first-cast failure before the fix; all 1,051 automated checks now pass, including 48 new combat-protection cases. Live Forever verification remains needed. Hidden early depletion or removal cannot be detected until the client exposes it; estimates end at their bounded deadline.

# 1.0.6

## Assisted marking

- Replaced automatic marking with compact, anchored secure Skull and X buttons and a quiet **ASSIST** status.
- Click Skull/X to set the selected target's mark; Shift-click Skull for X, Ctrl-click either to clear, and right-click for settings. Repeated clicks set the mark instead of toggling it off.
- Added secure Skull/X actions under **Paladin TankKit** in WoW's Key Bindings. Native **Raid Targeting** bindings remain the fallback. **Reassign old TankKit marking bindings after updating; existing keys are never overwritten.**
- Added optional subtle priority glow for selected, readable dangerous dungeon elites and observed casters. Existing markers, restricted data, non-elites, raids and world bosses suppress advice.
- Every marker change now requires player input. No automatic marks or death promotion occur in normal play. Mouseover only scouts; manual controls follow native selected-target rules, including non-elites.
- Replaced the persistent marking-block warning with help on hover. Group permissions and client restrictions still apply.
- Deferred protected HUD movement, scale and visibility changes until combat ends.

## Protection and reminders

- Added optional amber edges in the final two seconds of observed Iron Creed and Shieldsworn protection. Remembered estimates do not trigger the cue; Reduced Motion keeps it steady and Effects Off suppresses it.
- Added an optional soft absorb fill inside the existing active Bulwark icon. It uses this application's largest observed readable amount as its baseline, hides on secret values or removal, and preserves full-colour spell art. It never estimates capacity from health.
- Added an independent **Missing shield** reminder for grouped, assigned tanks. Equipment events update it immediately. Dead, mounted, solo, other-role and uncertain-equipment states suppress it.
- Added switches for expiration cues and Bulwark fill on **Protection**, and Missing shield on **Overview**, within the existing settings panel.
- Middle-click hiding and all existing restore controls continue to work on timers, protection badges and cleanse reminders.

## Paladin encounter guidance

- Updated six reviewed Forever 1.60.1 plans with Paladin-specific control and dispel guidance, including two additional reviewed plans for **The Baron** and **Viktor the Vile**.
- The reviewed override catalog now contains fourteen plans across four dungeons. Inherited reference notes retain their confidence labels.
- Witherfang and Viktor can show a private Purify/Cleanse cue only when the existing personal reminder detects your readable, removable Leech Poison. No automatic casts or party messages were added.

## Background scanning

- Shared indexed aura snapshots among timer, Devotion, protection and cleanse readers within each refresh. Each event receives a fresh snapshot.
- Kept immediate player aura/absorb updates, with fallback scans every second while idle and every half-second in combat. Seal and Holy Shield handoffs retain faster reconciliation.
- Throttled shield inventory fallback checks between immediate equipment/durability events.
- Kept animation pacing independent from background scans.

**Validation:** all 1,003 automated checks pass, including 34 assisted-marking and 44 protection/scanning checks. Secure clicks, keybindings and native combat data visibility remain client-dependent; offline checks do not replace live-client validation.

# 1.0.5

- Added fixed icons above the existing five-icon timeline for Iron Creed, Shieldsworn spell block, active Bulwark and Forbearance. New protection effects follow observed player buffs, including readable early removal and bounded remembered deadlines when timing is hidden.
- Added readable Bulwark absorb details on hover and optional Forbearance awareness for its existing cooldown and affected learned self-protection spells.
- Added a silent personal Cleanse/Purify reminder for client-filtered removable player debuffs. It respects learned spell capabilities, the Reminders master switch and its own toggle.
- Added a Protection settings page, individual switches, middle-click hiding, Restore all and /ptk restore support. Existing effects and Reduced Motion preferences apply to the new icons.
- Added twelve refreshed plans across four dungeons using Wowhead Forever 1.60.1 sources. Optional private ribbon cues respond to observed casts, engaged adds and selected health crossings; older reference notes cannot trigger these cues.
- Kept the existing sliding timer keys and automatic marking behavior. No loose-Skull/threat-loss alert was added.
- Added protection/cleanse and encounter regression scenarios, expanded hide/restore coverage and updated source/release documentation.

# 1.0.4

- Added middle-click hiding for all five ability timers and Forbearance, using saved per-character visibility settings without clearing tracking.
- Added restoration through individual Ability timers switches, a Restore all button and /ptk restore, plus tooltip guidance.
- Added 58 focused checks for hiding during combat, independent settings, tracking preservation and both restore controls.
- Added CurseForge packaging metadata and curated release notes for tagged release builds.

- Corrected the AUTO badge: it now requires a confirmed, currently readable automatic marker instead of merely an armed queue.
- Added LEAD, ARM, SET, HOLD and BLOCK states with live tooltip reasons and /ptk markstatus diagnostics.
- Clarified that assigned tank role does not satisfy TankKit's leader/assistant ownership policy.
- Normalized zero and nil unmarked results and fixed pre-pull retargeting stranding an unmarked queue.
- Detects ADDON_ACTION_BLOCKED / ADDON_ACTION_FORBIDDEN for marker writes, including a native refusal that does not throw a Lua error. Stops retries and never records phantom successful markers.
- A client-protected marking refusal is not repairable by leadership or /ptk resume. Direct users to Blizzard's own target-marker controls in that state.
- Removed Bindings.xml from the normal TOC XML list; it remains available to WoW's dedicated bindings loader.
- Added 25 regression checks for reporting, permissions, zero markers, pre-pull retargeting and refused marking actions.

# 1.0.3

- Missing Righteous Fury now gets a larger blinking orange warning and soft glow while grouped and assigned the tank role (or legacy main-tank assignment).
- Added the same alert for missing Devotion Aura. Another active aura type no longer substitutes for Devotion.
- Suppresses Devotion warnings when another group Paladin's aura is actually on the player and its rank is equal to or higher than the tank's best learned rank.
- Adds one debounced alert sound per missing-buff episode in party dungeons, with a separate sound toggle. No repeated sound spam for a continuously missing buff.
- Keeps unknown role, aura rank, caster or coverage data from creating false loss alerts. Death, mounting, solo play, other roles and preview mode suppress tank-buff alerts.
- Reduced Motion retains the stronger text/glow without blinking. Existing reminder switches remain independent.
- Updated reminder validation with 51 assigned-role, rank, caster, range, suppression, blink and audio checks.

# 1.0.2

- Replaced the earlier combat timer flow with independent aura and cast/cooldown tracking modules.
- Added read-only action-button, spell and macro intent observers, including fully hidden combat success payloads and both SENT/post-hook event orders.
- Confirmed requested casts now keep bounded countdowns when combat hides timers; real player buff/cooldown deadlines reconcile as soon as readable.
- Learned Seal durations are stored separately by Seal name. Reference fallback durations are labeled estimates; Judgement and Seal procs never refresh them.
- Prevented late old-Seal and same-Seal snapshots from overriding a fresh recast during handoff.
- Cached spell identity/artwork and deferred combat spellbook rediscovery so hidden metadata cannot erase an active tracker.
- Removed unknown and expired timer placeholders from the rail, retaining full-colour artwork.
- Added per-spell aura secrecy handling, faster resync and a loaded-version message with /ptk version.
- Added 43 focused tests for fully hidden combat, all five simultaneous timers, macros, request ordering, swaps, proc events, failed casts and mid-combat authoritative reconciliation.

# 1.0.1

- Fixed Seal procs being mistaken for recasts and clearing an existing buff timer.
- Added direct player aura lookups by name and spell ID when indexed buff scanning is unavailable.
- Consecration now prefers a readable player buff or ground-effect slot, preserves its independent cast deadline, and recovers missed casts from the ability cooldown start.
- Correlates readable cast requests with the exact successful cast GUID; requests alone never start timers.
- Added cooldown tuple compatibility and recovery through other learned spell ranks.
- Removed greyscale and artwork dimming from cooldown and unknown timer states.
- Added 28 regression checks for overlapping timers, target changes, restricted reads, cast correlation and icon colour.

# 1.0.0

- Automatic dungeon marking now starts from the Paladin's selected living elite. Mouseover and nearby party combat cannot start a queue by themselves.
- Selected targets can receive a pre-pull Skull; other elites join only with readable group engagement. Opening caster/danger priorities can adjust Skull before the queue settles.
- Kept manual overrides, CC protection, elite-only markers, confirmed-death promotion and manual-only raids/world bosses/outdoors.
- Fixed delayed cooldown updates being mistaken for readiness.
- Restored readable ongoing cooldowns after reloads, zoning and death.
- Rebuilt `/ptk` with the original emblem, gold lighting, animated switches and four focused pages.
- Added individual ability visibility and separate Righteous Fury, aura and equipped-shield reminder controls.
- Restyled boss-note buttons. Preview mode includes sample notes and cannot send party chat.
- Kept actual buff expiration for Seals and Holy Shield, talented/used Bulwark cooldowns and the equipped-only 20% shield warning.
- Added release descriptions, updated documentation and a media capture guide.

Automated checks cover simulated client behavior. Native-client visual review and real dungeon behavior should be recorded separately; passing offline checks is not proof of live combat behavior.
