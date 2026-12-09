# HUD jumps after a mob dies

Investigated December 9, 2026 against released commit 2d1bbd4 (1.1.1).

## Finding

Confirmed a code defect consistent with the report, reproduced with native-style geometry in the Lua test harness. This is not a live game reproduction and does not establish every possible cause of a movement report.

The old drag-stop handler subtracts UIParent:GetCenter() from the HUD's GetCenter() directly. These values use different coordinate scales whenever the HUD scale is not 1.0. PLAYER_REGEN_ENABLED then unconditionally calls Position(), restoring the incorrectly saved offset. Killing the last mob ends combat and exposes the error; UNIT_DIED itself does not move the HUD.

Reproduction: global UI scale .8, HUD scale 1.25, drag to physical coordinates (720,360) on a 1920x1080 surface, lock, enter combat, deliver a mob-death event, then leave combat. The regression fails against the released implementation and passes with the fix. The test changes only simulated dimensions and coordinates, not the user's game layout.

## Local fix

- Save new offsets in UIParent coordinates, converting effective scales when saving/restoring.
- Preserve the existing interpretation of old unversioned positions; do not force a saved-position migration.
- Normalize the anchor after dragging and stop/save an active drag before locking its handle.
- Defer interrupted drag completion until combat ends, avoiding protected frame changes during combat. Recover even when OnDragStop is missed.
- Honor queued resets without replacing them with an interrupted drag position.
- Reapply layout after combat only when a position/scale update or interrupted drag is pending.

## Verification and delivery

All 2,113 Lua assertions pass, including 303 position checks across four HUD scales, three global UI scales, two simulated resolutions, multiple placements, saved-coordinate restoration, death/combat transitions, locking, interrupted drags, deferred scaling, reset precedence and invalid coordinate reads. Existing combat-protection tests remain green.

The fix is included in version 1.1.2, authorized for release on December 9, 2026. No saved-variable edit or actual display change was performed during the investigation. Live in-game verification remains outstanding.
