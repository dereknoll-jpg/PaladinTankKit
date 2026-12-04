# Local 1.0.8 validation

The current regression suite validates one-line Yes/positive-score-percent or No-only output. Fixtures cover all three supplied gear examples, cloth, quest rewards without required-level metadata, equip spells, proc filtering, exact percentage math, equal/lower scores, cap-aware hit/expertise, leveling defaults, healing-only stats, aliases, unreadable/uncached data, shield removal, wearability, one-line dual-slot recommendations, ignored old expanded preferences, callback deduplication, caching and settings. Existing boss-note and combat/timer tests remain.

Live review: /reload, hover Refunded Ring and Excelsior Boots outside combat, then a clear upgrade. Confirm one verdict line, no stat breakdown/incomplete text, and a positive percentage only for an upgrade. Shift must not expand the section. Check the ring replacement label. The percentage is a relative item-score gain; actual combat outcomes are not simulated.

This revises the same unpublished local 1.0.8 build. No GitHub tag or CurseForge publication is performed.
