# 1.1.2 validation — December 9, 2026

- All 2,113 Lua assertions pass, including 303 HUD position checks. Lua 5.1 parsing, TOC loading, bindings, textures and non-Paladin isolation are checked by the existing suite.
- The position regression failed against released 1.1.1 and passes with the fix. Its geometry models native frame coordinates, effective scale and physical screen position independently.
- Position checks cover four HUD scales, three global UI scales, two simulated resolutions, multiple placements, saved-position restoration and legacy saved coordinates.
- Combat checks cover mob death, normal combat exit without layout writes, pending scale changes, interrupted drags, missed drag-stop events and protected-frame mutation guards.
- Locking during dragging, reset precedence, unavailable/secret coordinates and logical offsets after UI-scale/resolution changes are covered.
- Core, TOC and package metadata use 1.1.2. The archive and sole annotated release tag are PaladinTankKit-1.1.2.zip. The tag carries release/RELEASE_NOTES.md verbatim.
- Packaging and local installation use the existing verification scripts; the game display and saved settings are not edited.

Live in-game reproduction and visual verification remain outstanding. Automated native-style geometry checks confirm the code defect and fix; they do not replace a live game test.
