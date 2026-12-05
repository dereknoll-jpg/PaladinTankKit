# Paladin TankKit 1.1.0

## Gear advice

- Added Balanced, Survival and Dungeon Threat profiles.
- Higher-level gear now shows as an upgrade before it can be equipped. The tooltip includes the required level: Protection: Yes - +22.8% upgrade at level 40.
- Added an optional safeguard against replacing heavier body armor with Mail, Leather or Cloth. Lighter armor swaps are off by default. Cloaks and jewelry are unaffected.
- Fixed separate bonus armor being missed or counted twice, including Heavy Mithril Gauntlet.
- Fixed flat Defense bonuses on items such as Risen Sentry's Links when rating conversion data is unavailable.
- Incomplete item reads now retry instead of remaining cached.
- Added level, talent and Fury weapon-speed weighting, useful hit/Expertise/Defense limits, and the current health-per-Stamina conversion.
- Added Deathbone and Soulforge set handling. Static bonuses are included in comparisons; an optional safeguard preserves existing proc bonuses without estimating their uptime.
- Upgrade percentages compare weighted item scores: (new score - equipped score) / equipped score x 100.

## BiS gear

- Added gold pre-raid BiS labels for Farm Only, Realistic, Tier 0.5 and Max Threat & Damage setups.
- Added a personal farm checklist with item sources, saved checkmarks and ownership updates while the page is open.
- BiS labels, the checklist and gear recommendations have separate switches.

## Tank reminders and appearance

- Added preferred Devotion, Retribution, Fire Resistance, Frost Resistance and Shadow Resistance aura settings. Equal or higher-rank coverage from another group Paladin prevents duplicate reminders.
- Added optional metal icon rims, recessed edges, warm lighting and a fixed Skull/X mount.
- Updated protection icons with arrival sweeps, a single expiration pulse and smooth readable absorb depletion.
- Added separate material and animation controls. Reduced Motion, effects-off and middle-click hiding remain supported.
- Added Gear advice and BiS farm list settings. The existing five sliding timer types and fixed protection row are unchanged.
