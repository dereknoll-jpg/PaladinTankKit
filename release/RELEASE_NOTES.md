# Paladin TankKit 1.2.0

## Emergency Divine Intervention

- Added an optional SOS button on the right of the HUD with original emergency artwork, warm lighting and a dedicated keybinding entry.
- Added precombat recipient selection for resurrection-capable party classes, with healer-first ordering, healer-only mode, a preferred recipient and preferred-only mode.
- Added secure living-party conditions and qualified recipient names. Dead or departed members cannot redirect the action onto your current target, and party-slot changes cannot select a different player.
- Added native recipient-condition validation. Unexpected or unavailable parser results leave DI unarmed.
- Added Check recipients (no cast) under /ptk > Emergency DI.
- DI starts disabled. Secure recipient and visibility settings are changed outside combat. Right-click SOS for settings; middle-click to hide outside combat.

Recipient eligibility uses class and level; another player's trained resurrection spell cannot be inspected. Range, line of sight, cooldown and reagent requirements still apply. An earlier living recipient who is offline or out of range can prevent a cast rather than advance to another recipient. No automatic casts or party messages are sent.

## BiS wardrobe

- Added /ptk wardrobe and a Wardrobe button on the BiS farm page.
- Added a character-screen view with 17 equipment positions, a native player model, profile goals, item artwork, sources and equipped-item details.
- Goal hovers use native item tooltips and the existing Protection upgrade advice.
- Shared collection progress with the farm list. Clicking a slot checks or unchecks its collected status.
- Added a character-model switch, smooth entrance and hover lighting, and support for Effects, State transitions and Reduced Motion settings.
- The farm-list switch controls wardrobe availability. No additional sliding timers were added.

## Gear calculations

- Separated spell-only and melee-only critical chance in item parsing and player projections. Healing-only crit is excluded from the offensive estimate.
- Added Righteous Fury's extra Holy-threat multiplier relative to white damage.
- Added Holy Shield's separate 20% threat bonus to its modeled contribution.
- Retained the one-line Yes/percentage or No recommendation. Percentages remain reference-encounter estimates, not exact combat-performance predictions.

## Backend

- Shared equipped/owned snapshots between the farm list and wardrobe; limited count queries to the selected profile.
- Removed duplicate regeneration API reads and duplicate boss-note lookups within a HUD render.
- Limited settings-control animation to the visible page.
- Stopped unrelated item-data arrivals from flushing completed gear comparisons.
- Kept inventory reads outside combat and out of animation callbacks. Deferred new rescue-button creation and secure configuration while in combat.

Validation: 2,280 automated assertions pass, including 75 DI checks, 82 wardrobe checks and five backend call-count checks. Native DI casts and the wardrobe's live in-game appearance have not been independently verified.
