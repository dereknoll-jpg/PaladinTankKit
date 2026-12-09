# Paladin TankKit 1.1.2

## HUD positioning fix

- Fixed the HUD jumping after the last mob dies and combat ends when using a non-default HUD scale.
- Corrected how dragged positions are saved and restored across different HUD and UI scales.
- Removed unnecessary HUD repositioning after every fight. Pending scale and position changes still apply after combat.
- Fixed locking the HUD during a drag failing to stop and save its position.
- Fixed combat interrupting a drag and restoring an older position. Interrupted drags now finish safely after combat, including when the drag-stop event is missed.
- Fixed queued position resets being overwritten by an interrupted drag.
- Existing saved positions retain their previous placement; new drags use the corrected coordinate handling.

Validation: 2,113 automated assertions pass, including 303 HUD position checks covering scale combinations, saved-position restoration, combat transitions, locking and interrupted drags.
