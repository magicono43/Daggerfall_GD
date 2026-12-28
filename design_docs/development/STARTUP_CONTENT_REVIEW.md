# Fresh-character startup review

Source inspection on 2026-11-18. Reference paths below are relative to the read-only DFU tree. The user approved the grant table, conditional lights, opening queue, exterior adaptation and M3 economy ownership on 2026-11-18.

## Baseline grants

Every character receives a spellbook, equipped gender/race-appropriate shirt and pants, randomized shirt dye and pants variant, and 100 gold, in addition to applicable biography outcomes. Five torches and two candles are conditional on DFU's PlayerTorchFromItems setting.

| Career | Equipment | Starting spells |
| --- | --- | --- |
| Mage | Steel shortsword | Fenrik's Door Jam (classic ID 1), Slowfalling (classic ID 37), Buoyancy (classic ID 2), Balyna's Balm (classic ID 97), Shock (classic ID 8) |
| Spellsword | Iron saber | Shock (classic ID 8), Chameleon (classic ID 44), Slowfalling (classic ID 37) |
| Battlemage | Iron saber | Shock (classic ID 8), Buoyancy (classic ID 2), Slowfalling (classic ID 37) |
| Sorcerer | Steel shortsword | Fenrik's Door Jam (classic ID 1), Slowfalling (classic ID 37), Buoyancy (classic ID 2), Balyna's Balm (classic ID 97), Shock (classic ID 8) |
| Healer | Iron mace | Balyna's Balm (classic ID 97), Buoyancy (classic ID 2), Fenrik's Door Jam (classic ID 1), Slowfalling (classic ID 37) |
| Nightblade | Iron shortsword | Chameleon (classic ID 44), Buoyancy (classic ID 2) |
| Bard | Iron shortsword | Slowfalling (classic ID 37) |
| Burglar | Steel tanto | None |
| Rogue | Iron saber | None |
| Acrobat | Iron shortsword | None |
| Thief | Iron shortsword | None |
| Assassin | Iron longsword | None |
| Monk | Steel staff | None |
| Archer | Iron long bow; steel battle axe; 24 iron arrows | None |
| Ranger | Steel battle axe | None |
| Barbarian | Iron warhammer | None |
| Warrior | Iron broadsword | None |
| Knight | Iron longsword | None |
| Custom | Iron longsword | Spellsword set if at least one primary or major magic skill, otherwise none |

Sources are Assets/Scripts/Game/Items/ItemHelper.cs#AssignStartingGear, Assets/Scripts/Game/Utility/StartGameBehaviour.cs#SetStartingSpells and Assets/Resources/StartingSpells.txt. Spell names are source labels; stable conversion and actual definitions remain governed by DATA/MAGIC.

Biography effects precede gear/spells in StartNewCharacter. The progression baseline is captured afterward. The approved creation draft must identify already represented effects to prevent duplicate application. Biography outcomes are data-dependent, so the selected draft's resolved effects and grants must be included in each startup fixture rather than adding a universal biography reward.

### Interim PH implementation

The [PH-22 delivery](evidence/PH-22-CREATED-ENTRY-2026-12-21.md) implements
these grants through [ph_grants.json](../../main_project/content/scenarios/ph_grants.json).
Stable address `session.scenarios:catalog#privateers-hold-grants` accepts
replacement or top-level patch. Supply the complete equipment and spell
arrays for a changed `class-00` through `class-17` or `custom` row.
Empty spell arrays are valid. Custom eligibility uses the primary and
major sets only. The item-light supply option defaults off, matching
`PlayerTorchFromItems=False` in DFU defaults. It affects the initial
inventory only. Existing local lighting and portable light controls continue.

Material indices, money, lights, male and female clothing, spellbook and
eligible schools are separate fields. Final publication checks references
against the candidate. Starting clothing uses current paper-doll body
mappings and assigned dye and style. Biography plate gauntlets use the
fixed non-leather variant 1 in the replaceable biography policy.
Gold adjustments stay ordered, with a floor at zero after each, before the
base grant. Biography skill changes are already represented in final skills.
Retained but deselected answers cannot grant anything.

Classic spell source addresses use zero-based ordinals. Pinned Buoyancy
(legacy 2, ordinal 1) records Cold for a Magic-only water-walking effect.
MAGIC converts the exact shipped data field to Magic at spell resolution
and preserves the raw element, coordinates and correction metadata.
A package or loose data field owns its chosen element, even if it retains
the stock source receipt. The shared raw catalog remains unchanged for
native ITEM compatibility. The [delivery record](evidence/PH-22-CREATED-ENTRY-2026-12-21.md)
gives the input digest and provider checks.

## Playable starting locations

**2026-12-27.** The user chose [IMP-036 Increment 1](handoffs/IMP-036-INCREMENT-1-PROMPT.md)
to finish world setup and make both approved starts playable. New Game
defaults to the deep cave. Capture the saved outside option at submission.
An exterior start begins at the actual entrance without having traversed
the dungeon. The [delivery sequence](tasks/IMP-036.md#delivery-sequence)
permitted control before opening quests for Increment 1 only.

[Accepted starts and grant review](evidence/IMP-036-1-STARTS-2026-12-27.md#user-acceptance) use the
positive `creation/start_in_dungeon` preference. Uncheck it to start at
the published entrance. An unvisited exterior uses the normal discovery,
standing, accounts and daily sky. No starting dungeon population, map or
departure is generated. Native continuation restores these facts without
dispatching opening content. The insertion point in
[CORE](../../main_project/scripts/session/session_lifecycle.gd) follows
the native completion branch and precedes fresh success.
[Increment 2](handoffs/IMP-036-INCREMENT-2-PROMPT.md) replaces that interim release
on both fresh routes. Existing characters retain their saved state.
The user [accepted Increment 2 and IMP-036](evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance)
through `2335bf4c` on December 27, 2026.
The two native programs retain the pinned IDs. Tutorial decline or
completion earns the Curse handoff. Story initialization earns the
backbone handoff and retains one visible Emperor mission. Neither
downstream script is executable here.

## Opening trace

StartNewCharacter initializes accounts/houses, regional data and weather, then starts _TUTOR__ before _BRISIEN. The source releases pause before those starts; the approved target retains entry gating through immediate presentations.

`_TUTOR__` prompts 1010. Accepting arms its first lesson timer and
queues 1012. `_BRISIEN` initializes its journal entry and says 1025.
The [created-entry fixture](../../main_project/tests/created_entry_cases.gd)
checks the visible order by definition and message, including the
accepted continuation behind the already queued story.

_BRISIEN's invitation clock has a 7–14 day range. Its reminders and later events retain authored timers and must not be awaited or accelerated at startup.

Approved deterministic immediate queue: tutorial accept/decline, main-story opening, then tutorial page 1 if accepted. Release player control after that immediate queue settles. Later tutorial pages retain their triggers.

## Approved exterior adaptation

The saved creation branch selects [storm and mission wording](../../main_project/content/faction_quest/Brisienna.txt)
and [orientation and controls](../../main_project/content/faction_quest/Tutorial.txt).
Use live binding labels. The outside character can travel without a visit.
After 1041, check actual PH presence and observe exit if still inside.
The separate 1045 edge requires a committed city arrival.

## M3 initialization gap

**2026-12-27 update.** The user [accepted the shared initializer](evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance).
Use it on both routes and verify failure and clean retry. The original
requirement follows.

Deliver an independently verified early account/property initialization increment under IMP-037's ECON ownership, shared by IMP-036. It produces the native initial account/property projection and no new deeds, possessions or entitlements by implication. IMP-045 later adds full account instruments, lending and deadline behavior against that projection. Compare source SetupAccounts/SetupHouses and approved ECON starting defaults before fixing the fixture values.

## Approval and fixtures

The user confirmed all choices, explicitly including five torches and two candles when item-based lighting is enabled. SetupAccounts and SetupHouses construct per-region default records in the source. The native initializer uses stable region keys and starts with zero deposits/debt and no property ownership, subject to explicit approved biography/start contributions. Pin class grant and startup payload fixtures to these tables and the selected draft before integration acceptance.
