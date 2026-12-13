# Paladin TankKit

**Mark. Track. Protect.**

Current release: **1.2.1**. Wardrobe-first navigation, three pre-raid gear plans, gold tooltip goals and optional raid DI.

A clean tanking companion built for **Protection Paladins in WoW Forever**. Keep your timers, active defenses, target markers and gear advice together in one compact HUD.

## Know which gear to keep

Compare loot against what you wear with a simple **Yes / No upgrade** recommendation. Choose **Balanced**, **Survival** or **Dungeon Threat** to match your priorities.

Higher-level upgrades are worth keeping, too:

**Protection: Yes - +1.2% upgrade at level 40**

Player-based comparisons use your health, armor, shield, avoidance, weapon damage, talents and mana regeneration, including Spirit and Reverence. Optional Deathbone and Soulforge safeguards protect set bonuses. Lighter body-armor swaps require an opt-in.

The wardrobe opens first, with your character and three pre-raid plans: **Budget**, **Hit-capped + AV**, and **All-in**. Track collected pieces and hover to compare. All target boss crit immunity; the latter two also reach melee hit cap with 3/3 Precision. Budget avoids AH gear, Reals and AV. Optional gold labels identify plan pieces. [Set totals, costs and formula audit](PaladinTankKit/RAID_ENTRY_RESEARCH.md).

Open **/ptk** for the wardrobe, equipment slots, sources and collection progress. **Options** keeps gear preferences in the same section. `/ptk wardrobe` navigates there directly. The character model and effects remain optional.

The **Emergency DI** page prepares eligible recipients before combat. Enable **Allow DI in raids** to include raid members. DI defaults on for new settings, with healer-only/preferred-only off; saved choices are preserved. Use **Check recipients (no cast)** to inspect the prepared list. Large raids use an explicit bounded shortlist. Native membership/life, range, line of sight, cooldown and reagent rules apply. Another player's resurrection training cannot be inspected.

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

Extract `PaladinTankKit-1.2.1.zip` into `World of Warcraft/_forever_/Interface/AddOns/`. The addon file should be at `AddOns/PaladinTankKit/PaladinTankKit.toc`. Restart the game after a first installation; use `/reload` after an update. Settings are saved per character.

## Development

Run `npm ci`, `npm test`, and `npm run package`. The archive uses the version in the TOC. See [the gear model](PaladinTankKit/GEAR_MODEL.md), [the set and formula audit](PaladinTankKit/RAID_ENTRY_RESEARCH.md) and [release validation](release/VALIDATION-1.2.1.md). Full release notes are in [release/RELEASE_NOTES.md](release/RELEASE_NOTES.md).
