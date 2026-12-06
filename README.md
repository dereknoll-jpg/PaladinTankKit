# Paladin TankKit

**Mark. Track. Protect.**

A clean tanking companion built for **Protection Paladins in WoW Forever**. Keep your timers, active defenses, target markers and gear advice together in one compact HUD.

## Know which gear to keep

Compare loot against what you wear with a simple **Yes / No upgrade** recommendation. Choose **Balanced**, **Survival** or **Dungeon Threat** to match your priorities.

Higher-level upgrades are worth keeping, too:

**Protection: Yes - +1.2% upgrade at level 40**

Player-based comparisons use your health, armor, shield, avoidance, weapon damage, talents and mana regeneration, including Spirit and Reverence. Optional Deathbone and Soulforge safeguards protect set bonuses. Lighter body-armor swaps require an opt-in.

Gold **pre-raid BiS** labels identify Farm Only, Realistic, Tier 0.5 and Max Threat & Damage gear. A personal checklist tracks collected pieces and shows where to find the rest.

*The example percentage is illustrative. Percentages estimate the change for your selected goal under a reference encounter; they are not exact combat-performance predictions. Player-based comparisons can be switched off to use legacy item weights.*

## Your protection, at a glance

One timeline tracks your **active Seal, Consecration, Hammer of Justice, Holy Shield and Templar's Bulwark cooldown**. Inactive trackers stay hidden.

Small fixed icons above the bar show **Iron Creed, spell-block protection, Bulwark's active shield and Forbearance**. Readable absorb depletion and gentle expiration lighting make the important changes easy to spot.

## Ready for the next pull

- **Skull and X marking:** fixed buttons, secure keybindings and a subtle dungeon priority glow. Marks require your click or keypress.
- **Tank reminders:** missing Righteous Fury, your chosen aura, an unequipped shield and low shield durability. Group aura coverage prevents redundant reminders.
- **Personal cleanse:** a quiet prompt for removable debuffs matching your learned Cleanse or Purify.
- **Boss notes:** compact plans for supported dungeon bosses, with a button to share the plan to party chat.

## Keep it your way

Features have individual controls. Adjust the HUD scale and position, choose warm metal lighting, disable animations or use **Reduced Motion**.

**Middle-click a timer or protection icon to hide it.** Restore it in **/ptk → Ability timers or Protection**, or use **/ptk restore**.

**Type /ptk to get started.** Paladin-only. Built for WoW Forever 1.60.1.

## Installation

Extract `PaladinTankKit-1.1.1.zip` into `World of Warcraft/_forever_/Interface/AddOns/`. The addon file should be at `AddOns/PaladinTankKit/PaladinTankKit.toc`. Restart the game after a first installation; use `/reload` after an update. Settings are saved per character.

## Development

Run `npm ci`, `npm test`, and `npm run package`. The archive uses the version in the TOC. The current version is `1.1.1`. See [the gear model](PaladinTankKit/GEAR_MODEL.md), [research sources](PaladinTankKit/PROTECTION_RESEARCH.md) and [release notes](release/RELEASE_NOTES.md).
