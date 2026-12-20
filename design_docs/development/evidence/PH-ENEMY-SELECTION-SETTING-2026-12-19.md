# Alternate Random Enemy Selection · 2026-12-19

The user confirmed that their DFU playtests used this enhancement and asked
for a checkbox defaulting off. See [the first comparison](PH-RANDOM-SPAWNS-2026-12-19.md)
for the distribution, Warrior, licensing and gameplay limits, and
[the population contract](../DUNGEON_POPULATION_CONTRACT.md) for selection rules.

## Stock behavior

In the pinned DFU 1.1.1 source under `Assets`, `Resources/defaults.ini.txt`
line 182 and `Scripts/SettingsManager.cs` define, load and save the boolean.
`Scripts/Game/UserInterfaceWindows/DaggerfallAdvancedSettingsWindow.cs`
lines 337 and 477 place it in the right column under Enhancements → Game,
above enemy infighting, and commit on close.
`StreamingAssets/Text/GameSettings.txt` lines 128–129 supply the caption
“Alternate Random Enemy Selection” and hover help “Create random enemies
in dungeons with more variability.” No separate toggle cue was identified.

The project uses its existing scrollable **Settings / Setup** and pause
**Settings** panels, including their native checkbox, keyboard focus and
immediate application with visible save status and retry. It has no separate
DFU enhancements tab. Both panels put the option immediately before enemy
infighting and use DFU's English caption and help. The available DFU images
show the dungeon map. Settings comparison used pinned source and strings.
No Unity or classic executable was launched.

The preference lives in `settings.ini` as `[npc] alternate_random_enemy_selection`.
A missing key defaults to false through normal startup validation. Effective
settings initialize WORLD after successful publication. A rejected edit keeps
the last accepted value. A failed write keeps the accepted preference in
memory until retry or shutdown. The choice applies to new games. No settings
file from a real user was edited.

## Population and mods

* Default stock PH gives the same flag the same type on all four border
  placements. The classic table from LocationId 50050 produces 14 Rats,
  six Bats, six Archers, four Rogues, three Imps, three Thieves, three
  Skeletons, two Grizzly Bears and one Orc across all 42 markers. No
  population draws precede the first ambient encounter check.
* Alternate selection leaves the 25 fixed markers intact and rolls once
  per dry random marker. The project uses its session RNG with the DFU
  level 1 distribution. Higher-level regeneration, new water tables and
  exact Unity random sequences remain outside scope.
* WORLD refuses to change selection during entry delivery or recovery.
  It releases outstanding selection work on delivery or retirement. Current
  assignments retain their branch through the existing slot index and
  profile guard. Validation checks the original policy and NPC links,
  independent of current settings. No action history, reroll, new schema
  or save migration. Older saves using different resolved content can
  still fail the existing compatibility guards.
* The [profile](../../../main_project/content/npc/caster_population.json)
  keeps both policies in one published record. Preflight and NPC slot
  identity cover the full reachable pool in either mode. The switch adds
  no domains, resources or records. See [mod examples](../../../main_project/content/npc/README.md).
  The `text.catalogs` collection `settings` accepts CSV `add` keys
  `npc.alternate_random_enemy_selection.label`, `.tooltip`, `.saved`
  and `.unsaved` with the same prefix and no placeholders. English
  fallbacks remain available without a catalog.

## Checks and cost

Windows, Godot 4.7.2 stable, repository base 4cd4d65 with local edits.
The [setting checks](../../../main_project/tests/ph_population_setting_cases.gd)
use the real controls with disposable preferences and the ordinary PH
entry. [Stronghold checks](../../../main_project/tests/ph_stronghold_cases.gd)
read the selected MAPS record and effective RDB sources. The classic
oracle generates all 256 slots from the interior location ID and compares
the six reachable slots. The alternate oracle derives the stream from
32 zero bytes, sorts source records and replays one choice per random
marker. Both check type, slot and position of every actor. Changing the
saved slot to the other mode or substituting an invalid actor fails validation.

The writer exercises a malformed value, owner rejection, an injected
settings publication fault, retry and the enabled opening. The reader
starts in another process, checks the persisted true value, switches it
off, then restores the same residents and checks for zero selection draws.
The pause case switches the other way during a default visit, checks the
existing residents, guard validity and untouched RNG, then checks that a
dismissed control cannot submit a stale change.

Full-composition headless measurements in milliseconds, 42 actors,
same seed, 60 FPS cap. The two writers used the same alternate roster.
The baseline is the preceding [alternate-only writer](PH-RANDOM-SPAWNS-2026-12-19.md)
in `ph-population-headless-a1b55ec6a05f490bbf88587757a37a81`.

| Case | Content preparation | Entry | 1,680 point reads | 13 updates | Population draws |
| --- | ---: | ---: | ---: | ---: | ---: |
| Earlier alternate writer | 13713.0 | 3381.1 | 18.71 | 81.96 | 17 |
| Checkbox enabled writer | 13469.6 | 3210.2 | 18.55 | 82.33 | 17 |
| Default inventory | 13517.0 | 3105.3 | 20.64 | Different course | 0 |

These are individual observations, with no speedup or worst-case claim.
The default visit prepared 80,077 assigned spell pixels against 146,273
in the alternate writer. Both keep the full eligible closure in preflight.
Selection adds one policy lookup for each profile marker during construction
and validation. No per-frame polling or new retained work was added.

## Focused mod review

The new field is optional. A six-slot custom default using a Nightblade
passes the validator and leaves the independent pool intact. Duplicate
flags, incomplete slots and types outside the pool fail. These are
detached adapter checks. The following checks also ran through real
publication and the game.

* With the checkbox off, installed and loose weighted replacements
  removed inherited default flags. The loose Orc/Thief pool reached
  actors. Editing the file after publication left the published pool
  intact. A loose CSV supplied a new visible caption and tooltip, with
  the same control identity and false default.
* With the checkbox on, the existing mapped Nightblade package still
  owned all six bindings and correlation. The flag 3 Nightblade appeared
  at the expected source with zero opening draws.

The earlier [review](PH-RANDOM-SPAWNS-2026-12-19.md) covers the Warrior
and combat definitions carried over unchanged. This follow-up tested
the new override and preference paths. It did not repeat unrelated combat
and negative-publication courses.

## Reproduction and limits

Use `main_project/tools/verify_ph_population.ps1 -Mode <mode> -Focus <focus>`.
The rest and stock rows use `verify_ph_rest.ps1 -Mode headless -Stage encounter`
and `profile_launch.ps1 -Mode headless -Stage stock`. Exact roots relative
to `main_project/tests/.runs/` retain source identities and reports.

| Focus | Outcome | Root |
| --- | --- | --- |
| inventory | 542 | `ph-population-headless-151f8680321c420d9b6e9e7eec3cbeb9` |
| native | 719 writer, 316 reader | `ph-population-headless-f5584111ca5348ba9ab0a995bf951253` |
| native | 749 writer, 319 reader | `ph-population-rendered-9e5be65bfd16436e8047567497771bfc` |
| inventory | Failed fixture | `ph-population-rendered-0b6b388d4b1a4236a3ba037b2e0ae164` |
| inventory | 568 | `ph-population-rendered-bbc3009cbf5c4e8394365d14065fbdb6` |
| mod | 179 | `ph-population-headless-72e59d3f4ae848fc80985ad255db25b4` |
| nightblade | 540 | `ph-population-headless-43f33c6f38084073aa34dc0f809a5720` |
| retry | 445 | `ph-population-headless-8659577362a1423f8faba5b34b8f40c7` |
| encounter | Failed timing | `ph-rest-headless-65b2c966664a47ca8de5ac27edb3f3af` |
| stock | 11 | `launch-audit-headless-4d26d6c4ca8f4c73b3bca80b00756b50` |
| encounter | 60 | `ph-rest-headless-76fa43cee70f41cf9d84e6b8979eae08` |

Both native launches used separate writer and reader processes. The
rendered writer clicked the actual control. Reviewed `population-setting.png`
in the rendered native root and `population-default.png` in the passing
rendered inventory root at 1152×648. Both show the complete English label,
checked in Setup and unchecked in pause Settings. The first pause fixture
looked up the control before a deferred render replaced it. The corrected
fixture waits for the actual panel before resolving the control. This
change and the later mod-only CSV fixture leave the prior native and
headless gameplay observations intact. The retry case rejected six
attempts to change policy mid-construction, checked all 102 body and
marker combinations and finished with exactly 17 draws.

The first classic rest fixture used zero initialization bytes. Its first
successful gate arrived at minute 199, interrupting the segment ending
at 200 minutes. The maintained course needs the segment ending at 70
minutes with one hour credited. Using `0c` followed by 31 zero bytes with
zero opening draws gives the first gate at minute 63. One Rat appeared
8.04 m away and all 42 authored markers remained intact. Only the rest
fixture input changed. Neither the gameplay policy nor the elapsed-time
assertions changed. The prior 17-draw rest example describes the
alternate-only build. No new ambient RNG stream was introduced.

Stock launch matched 70 domains, 88 resources and 40,057 records. The
known Windows certificate-store diagnostic and one stock-launch ObjectDB
exit warning remain. The failed rows are excluded from passing evidence.
All eleven current run roots were compacted after child exit. Reports,
captures and verified archives of 84 inputs remain. Compaction removed
114 disposable files (69,155,650 logical bytes). No copied build or historical
storage sweep. Global size unmeasured.

Comprehensive PH and project regression, broad platform and performance
checks, and Windows debug and release exports remain **deferred, awaiting
explicit user instruction and authorization**. Parent and milestone
acceptance remain open.
