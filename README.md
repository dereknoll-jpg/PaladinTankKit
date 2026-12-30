# Paladin TankKit

**Mark. Track. Protect.**

A clean tanking companion for **Protection Paladins in WoW Forever**. Get useful gear advice, readable timers and essential tank tools without filling your screen.

## Arrange your frames and bars

Use **/ptk → Settings transfer** to share TankKit preferences, bar visibility, and saved layouts between characters. New profiles start with the TankKit preset for unit frames, skinned action bars, and the Five-Second Rule.

- **Unit frames.** Preview and position Solo, linked Party, and 20- and 40-player Raid layouts from **/ptk → Unit frames**. The frames work with Clique. The raid member you're targeting gets a bright gold edge.
- **Action bars.** Turn on **Skin WoW action bars** under **/ptk → Action bars** for the optional forged artwork. Use **Unlock all bars** or `/ptk bars` to move the bars and XP track. Snap to the grid, to nearby bar edges, or use both.

## Know which gear to keep

Compare loot with what you wear: **Yes or No**, with an estimated percentage for upgrades. Advice considers your stats, talents, threat, survival and supported built-in effects and set bonuses. Applied enchants and shield spikes stay out of the item comparison.

Choose **Balanced**, **Survival** or **Dungeon Threat**. Higher-level upgrades include the level needed to equip them.

## Plan your next upgrades

Open the wardrobe to explore **Dungeon budget**, **Pre-raid + AV** and **All-in** plans. Switch between gear and enchants, see the talent and enhancement requirements for the listed caps, and track collected pieces. Plan items receive gold tooltip highlights.

## Keep the important things in view

- **Ability timeline:** active Seal, Consecration, Hammer of Justice, Holy Shield and Templar's Bulwark cooldown.
- **Protection icons:** Iron Creed, spell-block protection, Bulwark's active shield and Forbearance above the bar.
- **Assisted marking:** anchored Skull/X buttons, keybindings and a subtle dungeon priority glow. Mark with a click or keypress.
- **Emergency DI:** a dedicated rescue button for a living resurrection-class party member, with optional raid support.
- **Tank reminders:** Righteous Fury, your chosen aura, an equipped shield and shield durability.
- **Personal cleanse reminders** and **dungeon boss notes** you can share to party chat.

## Make it yours

Enable the features you want. Adjust position, scale, glow and animation, or choose Reduced Motion.

**Middle-click a timer or protection icon to hide it. Restore hidden items with `/ptk restore`.**

**Type `/ptk` to get started.** Paladin-only. Built for WoW Forever 1.60.1.

## Current release

**2.0.2** adds a PvP wax seal, unit levels, optional last names, and richer unit-frame tooltips. **2.0.0** introduced opt-in, Clique-compatible Player, Target, Target of Target, Party, and 20- and 40-player Raid frames. Open **/ptk → Unit frames** to enable or preview layouts, configure auras and emergency buttons, and adjust positions or scale. [Release notes](release/RELEASE_NOTES.md). [Gear plan details](PaladinTankKit/WARDROBE_PLAN.md).

## Installation

Extract `PaladinTankKit-2.0.2.zip` into `World of Warcraft/_forever_/Interface/AddOns/`. The addon file should be at `AddOns/PaladinTankKit/PaladinTankKit.toc`. Restart the game after a first installation or use `/reload` after an update. Settings are saved per character.

## Development

Run `npm ci`, `npm test`, `npm run test:gear` and `npm run package`. See [the scoring model](PaladinTankKit/GEAR_SCORING_MODEL.md) and [sources](PaladinTankKit/GEAR_SCORING_SOURCES.md).
