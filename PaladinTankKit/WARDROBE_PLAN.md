# Wardrobe plans — 1.2.4

Reviewed December 14, 2026 for WoW Forever 1.60.1. The three plans are independent collection goals, not mandatory entry requirements or a claim of universal best gear.

| Plan | Intended enemies | Defense goal | Enchanted plan Defense | Melee hit | Gear Stamina |
|---|---|---:|---:|---:|---:|
| Dungeon budget | Level 62 or below | 435 | 436 | 6.5% | 196 |
| Pre-raid + AV | Level 63 | 440 | 441 | 8.6% | 199 |
| All-in | Level 63 | 440 | 440 | 8.3% | 237 |

**These totals require level 60, 300 trained Defense, 5/5 Anticipation, 3/3 Precision and the planned enchants.** Without enchants, character Defense with these talents is 422, 411 and 410 respectively. Native stats, different talents or racial hit can change a player's results. These are plan totals, not a live cap check.

Use **Show enchants** in `/ptk` → Gear advice. The same slot cards show enhancements and their bonuses. A star marks an enchant needed for the listed Defense. Use **Show gear** to return to the collection checklist. Enchant cards are suggestions and do not mark gear collected.

## Enhancements

- All plans: head +150 health, neck +5 Defense, back +70 armor, wrists +9 Defense, shield +9 Stamina.
- Dungeon budget: Rugged Armor Kits on chest, hands, legs and feet; each supplies +5 Stamina and +40 armor. The neck and wrist enchants supply +14 Defense in total.
- Pre-raid and All-in: Wild Leather Armor Kits on those same four slots; each supplies +10 Stamina and +4 Defense. With neck and wrists, enhancements supply +30 Defense in total.
- The shoulder resistance enchant and weapon damage enchant are optional and do not establish either cap. Fiery is a practical weapon option; Crusader and Lifestealing remain alternatives. No universal proc-rate ranking is claimed.

Kits replace the usual enchant on a slot. They do not stack with another permanent enhancement there. Gear advice still compares raw items without applied enchants or shield spikes.

## Investment

Dungeon budget needs dungeon drops and quests for its gear, without AV or Reals. Enchant materials still cost gold or farming time. Gyth's Skull is the listed helm; The Black Helm is a health alternative that preserves the relevant cap in these outfits.

Pre-raid uses the AV exalted ring and shield, 250 Reals, and access to the Jarien/Sothos summon. It requires no expensive BoE epic or profession change.

All-in adds Stockade Pauldrons, Sageblade and the Tier 0.5 chain. The selected Soulforge pieces require the preceding chain and original set pieces; collecting only the four listed rewards does not bypass that work. No realm-specific gold price or guaranteed farming time is assumed.

## Verification

The item-only Stamina totals increase from 156/163/176 to 196/199/237. Using identical enhancements on old and new outfits, the research reference gains approximately 9.3% / 10.5% / 17.5% physical effective health. These are reference results, not the tooltip's overall upgrade percentage or a live player snapshot.

Run `node scripts/audit-wardrobe.cjs --write` to verify the runtime goals against the small pinned item/enchant snapshot. It checks slots, plate and shield requirements, permanent bonuses, talent assumptions, enhancements, caps, AV access, unique categories and health gains. It never averages a proc into a permanent cap.

Full research: `research/WARDROBE_REVIEW_2026-12-14.md` and `research/WARDROBE_PATCH_AUDIT_2026-12-14.md` in the project repository. Primary updates: [official Forever hotfixes](https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-11-2026/2403040). Data revision: `b052038be26ce017ad0dc92828b91f8b2965dd53` in the community [Forever item database](https://github.com/wowsims/forever/blob/b052038be26ce017ad0dc92828b91f8b2965dd53/assets/database/db.json).
