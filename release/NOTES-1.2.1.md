# Paladin TankKit 1.2.1

## Wardrobe and navigation

- `/ptk` now opens directly to the wardrobe, including when reopening the addon after visiting another page.
- Embedded the character model, equipment goals and collection progress in the main window. Removed the separate wardrobe popup.
- Moved Wardrobe and Collection to the top of the navigation. Gear preferences are available through Options beside the wardrobe.
- Kept the character model, glow effects, animations and Reduced Motion controls optional.

## Three pre-raid gear plans

Replaced the previous four guide outfits with three plans built around Defense, useful hit and the remaining survival/threat tradeoffs:

| Plan | Defense | Melee hit | Permanent Spell Power | Investment |
| --- | ---: | ---: | ---: | --- |
| Budget | 440 | 5.3% | 83 | Dungeon drops and quests; no required AH gear, Reals or AV reputation |
| Hit-capped + AV | 440 | 8.8% | 83 | AV exalted, 200 Reals and dungeon summon access; no expensive BoE epics |
| All-in | 441 | 8.0% | 188 | Crafted/world epics, Blacksmithing, AV, 250 Reals and Darkmoon tickets |

Plan totals assume level 60, 300 trained Defense, 5/5 Anticipation and 3/3 Precision. They do not require enchants, racial hit or temporary buffs. Without Precision, item hit is 2.3%, 5.8% and 5.0% respectively. These are outfit goals, not a display of the player's current stats.

- Added gold **PRE-RAID GOAL** tooltip labels showing Budget, Hit cap and/or All-in membership. Shared items list every applicable plan.
- Kept the simple **Protection: Yes - +X% upgrade** or **Protection: No upgrade** recommendation. Goal membership does not override the individual comparison.
- Added source and collection tracking for the new pieces, including the AV ring, currency purchases and dungeon summons.
- All-in includes self-crafted Warder's Wristguards and requires Blacksmithing for that exact outfit. The research notes include a non-smith alternative.
- Added reproducible item/set totals, acquisition requirements and comparisons with the previous list. Actual realm prices and completion times are not assumed.

The plans target ordinary level-63 boss crit immunity. For a level-60 tank facing level-62 enemies, the ordinary reference is 435 Defense; select the appropriate enemy level in Gear Options. No plan claims crush immunity or a universal best-in-slot optimum for every encounter.

## Gear calculations

- Added Consecration's spell-critical damage contribution to player-based gear comparisons.
- Added regression checks for the 435 Defense reference against level-62 enemies and the remaining crit exposure against level-63 bosses.
- Retained actual character stats, shield values, talents, Spirit regeneration and capped marginal hit/expertise in the existing comparison model. Percentages remain reference-encounter estimates.

## Emergency Divine Intervention

- Added **Allow DI in raids**, off by default. Eligible raid members can now be prepared before combat alongside the existing party support.
- Added current raid-membership and living/friendly conditions to the named-recipient action. Self and the current target are never fallbacks.
- DI defaults on for new saved settings. Healer-only and preferred-only restrictions default off. Existing saved choices are preserved.
- Large raids use a bounded recipient shortlist, with the preferred recipient and healers first. **Check recipients (no cast)** lists the actual prepared names.
- Cached roster identities between roster changes to reduce repeated scanning.

Recipients are selected from resurrection-capable classes and levels; another player's trained resurrection spell cannot be inspected. Range, line of sight, cooldown and reagent rules still apply. An earlier unavailable or out-of-range recipient can prevent the cast instead of advancing to another recipient. Protected settings are changed outside combat.

## Cleaner tooltips

- Shortened Skull/X, DI, timer, protection, collection and settings text to actions, essential status and controls.
- Removed implementation explanations from normal HUD hovers.
- Retained middle-click hiding and restoration through Ability timers, Protection or `/ptk restore`. DI can be hidden with middle-click outside combat.
- Added no sliding icons or extra combat bars.

Automated regression checks and the set-total audit pass. Native DI casts and the final live-client layout have not been independently verified.
