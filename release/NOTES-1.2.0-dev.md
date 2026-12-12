# Paladin TankKit 1.2.0-dev

- Added an optional DI emergency button on the right of the HUD, with original rescue artwork, warm emergency lighting and a keybinding entry.
- Added precombat resurrection-class recipient selection, healer-first priority, healer-only mode, preferred recipient and preferred-only mode.
- Added secure living-party conditions with no current-target fallback. Native recipient validation fails closed; Check recipients performs a no-cast diagnostic.
- Added the BiS wardrobe with character model, 17 equipment positions, selected-profile goals, native item artwork, sources, equipped-item hover details and the existing collected checklist.
- Added model-off, effects-off and Reduced Motion support for the wardrobe. No new sliding timers were added.
- Corrected spell-only/melee-only crit comparisons and added Righteous Fury/Holy Shield threat multipliers to player-based gear estimates.
- Shared farm/wardrobe ownership reads, removed duplicate regeneration and boss-note reads, limited settings animation to the visible page and stopped unrelated item arrivals flushing completed gear data.

Local test build only. Live client DI/wardrobe verification remains required. See AUDIT-1.2.0-dev.md for scope, calculations, native restrictions and test evidence.
