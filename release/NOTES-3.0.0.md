# Paladin TankKit 3.0.0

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
