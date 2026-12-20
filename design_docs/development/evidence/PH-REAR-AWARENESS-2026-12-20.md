# Privateer's Hold rear awareness · 2026-12-20

## Reproduction and cause

On base `5922f88`, a single rear hit cost an unaware Skeletal Warrior
4 HP at step 27. Knockback ended by 40. It then stayed in
`pursuit_stopped` through step 95 with no destination, no prior contact
and its forward vector pointing directly away. This occurred in a clear
upper hall with no doorway or other pursuer involved.

* [COMBAT](../../../main_project/scripts/combat/physical_settlement.gd)
  attributed contact to the correct attacker but supplied an empty clue.
  [NPC](../../../main_project/scripts/npc/sensing.gd) could select that
  actor without any destination or prior encounter to maintain by hearing.
* [Movement](../../../main_project/scripts/npc/movement.gd) stopped
  completely inside any search area. Even an enemy that had heard a nearby
  target could face away for the entire pursuit. Both paths predate the
  recent doorway work (physical outcome in `05bea9c`, area stop in `dca2f57`).
* [Skeletal Warriors](../../../main_project/content/npc/dungeon_enemies.json#L285)
  use the same stock sensing as other PH enemies. Their concealment counters
  do not bypass facing or occlusion. The course establishes the shared defect.
  It does not establish a higher incidence in skeletons.

## Reference and choice

In pinned DFU 1.1.1 (MIT), [weapon contact](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/WeaponManager.cs#L626),
including an [arrow strike](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/DaggerfallMissile.cs#L611),
and [attributed entity attacks](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Entities/DaggerfallEntityBehaviour.cs#L196)
reach [EnemyMotor](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L186).
When the previous target is absent, unseen or farther than 2 units, DFU
sets the target, copies the attacker's position to memory and prediction
and sets the give-up timer to 200. [Perception](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemySenses.cs#L431)
still determines sight. [Mobile 15](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/EnemyBasics.cs#L728)
has no special rear detection rule. This was a source comparison, without
a timed live DFU run.

[NPC-008-D03](../../design/GAMEPLAY_DECISIONS.md#npc-008-interview-decisions)
keeps the hidden attacker's location private. Use a local area from the
melee origin, incoming missile segment, or frozen spell contact. DFU can
react even on a failed accuracy roll. We use [COMBAT-010](../../design/systems/COMBAT/COMBAT-010.md)
landed hits including zero damage. Empty swings, misses and ineffective
material do not consume the response before a later component can land.
Peace and concealment breaks keep separate predicates. Spell reflections
and periodic damage add no positional witness.

[Sensing](../NPC_SENSING_CONTRACT.md#memory-prediction-retaliation-and-alert)
uses the resolved grid and radius (stock 2 m and 3 m), timers and retaliation
setting. The victim can use subsequent hearing to turn. A nearby sound can
quantize behind its listener, so try a grid point one cell along its
bearing only when both still fit the same area. The listener receives no
exact location from that adjustment. Unprovoked rear detection still
depends on Stealth, prior contact, or modded acquisition rules. Stock
sight retains its 180° cone, occlusion and concealment checks.

[Area arrival](../NPC_MOVEMENT_CONTRACT.md) stops travel and drops obsolete
detours. The current clue can turn the upright body on the same eligible
clock as ordinary movement. Holds, paralysis and forced movement retain
priority. MOVE releases the turn result on cursor handoff. NPC keeps
the settled outcome only until producer release. Current heading and
useful observation memory use existing native state. No new record,
replay, history, RNG draw, shipped profile or save schema.

## Focused evidence

Godot 4.7.2 stable Windows `ed1daf0bf`, console SHA-256 prefix
`C8F0A6BC45A1`. [Run the selector](../../../main_project/tools/verify_ph_population.ps1)
with `-Focus rear-hit` and independent `-Mode headless` and `-Mode rendered`.
The [fixture](../../../main_project/tests/ph_human_combat_cases.gd)
uses the stock review outfit, fixed PH skeleton record 00112 and controlled
starting poses 1.33 m apart. A stationary player in an odd game minute
prevents the first slow Stealth roll. Only the disposable steel weapon
profile is adjusted for a reliable survivable hit (range 4–4, accuracy
200). The inventory, swing gesture, contact, damage, knockback, sensing,
movement and physical facing use the production owners.

| Observation at 60 Hz | Before | Headless and rendered after |
| --- | --- | --- |
| HP loss and first clue | 4 at 27, none | 4 at 27, local area at 27 |
| Hearing | None | Step 28 |
| First turn after knockback | None | Step 41 |
| First sight | Absent through 95 | Step 57, 0.50 s after impact |
| Search movement | No destination | Five 20° turns before sight, no travel during turning |

Both modes passed 315 checks each, including native sensing capture on
the impact step and outcome release. The rendered manifest adds the
fixture hash (`818963577020`) after correcting the selector's source
inventory. Both runs used that same fixture and identical runtime sources.
No separate-process save/load was performed for this contact.

* [Sensing preparation](../../../main_project/tests/npc_sensing_preparation_cases.gd)
  passed 85 checks including no additional player pose reads, fresh sight,
  victim isolation, mod disablement, multiple components, retry, incoming
  arrow, immediate spell, pulse, reflection and close sound quantization.
  Arrow and spell checks use controlled settled records.
* [Movement pipeline](../../../main_project/tests/npc_movement_pipeline_cases.gd)
  passed 217 checks. For a persistent 180° rear sound, 11 eligible 62.5 ms
  intervals produced eight turns to within stock idle tolerance and zero
  route rays or body probes. Aligned, expired and repeated work produced
  no extra commits. Whole-frame timing remains unmeasured.
* [Stealth lifetime](../../../main_project/tests/stealth_lifetime_cases.gd)
  passed 113 checks, including covered detection, hidden outcomes,
  award recovery and controlled hydration. Older test doubles needed
  current language eligibility and live concealment. The preparation
  fixture isolates geometry loss with the clear-path option while no
  formula provider is bound. Earlier interrupted runs are excluded.
* [Back rooms](../../../main_project/tests/ph_back_room_cases.gd),
  `-Focus back-rooms-stealth`, passed 31 headless and 32 rendered
  checks across 226 steps per run. It exercises two other observers without
  hitting either one. The old fixture assumed two orcs in a level-one
  table that no longer contains them. The disposable setup now pins just
  those markers, excludes Orcish peace and reduces orc hit accuracy to
  keep the player alive throughout withdrawal. Stock sensing, Stealth,
  speeds, collision, attacks and door capabilities otherwise remain live.
  An empty target projection omits the prior-contact flag. Read that as false
  so the fixture can report its missing prerequisite without a type error.

The earlier closed-door run ended in player death at step 219. Its trace
also exposed an independent ordering problem at step 127. A door slide
carried the east orc inside the heard radius at (64.501, 13.731, −22.454)
but still requested the east door. The corrected check ends voluntary
travel after contact and before a door request. With identical approach
and clue at steps 125–129, the east door stayed shut (revision 0), while
the south orc opened its own door and crossed at step 44. Both initially
detected the player through cover on failed Stealth rolls. Neither
gained sight from those rolls.
The movement pipeline was rerun after the ordering change. The earlier
rear-hit observations remain valid because forced knockback, stationary
turns and subsequent sight bypass the changed area travel branch.

## Scope and retention

Raw checks and logs are local to `main_project/tests/.runs/`. Godot
logged its existing Windows certificate store warning. No script error
was accepted as a pass. The focused runs leave comprehensive feature,
project, cross-owner SAVE and Windows debug/release export qualification
deferred, awaiting explicit user instruction and authorization.
No milestone or parent acceptance changed.

| Owned run directory | Evidence |
| --- | --- |
| `ph-population-headless-452e525076c441259742961c9784d995` | Invalid swing setup, excluded |
| `ph-population-headless-d00023546f554c07a870d8d61c0edf24` | Reproduced missing clue and turn |
| `ph-population-headless-134a4ec61b634064b73bf4fae89167dc` | Initial repair, superseded by next checks |
| `ph-population-headless-2f55927f6e3649fbb7b771deb193f7d6` | Rear hit, 315 passed |
| `ph-population-rendered-4f44fae451f14eceac21ee0438f9082c` | Rear hit, 315 passed |
| `ph-population-headless-ad8c6639b1fa4227a4fbe9d6423fd6d6` | Orcs absent, excluded |
| `ph-population-headless-176f567b34f34f4b9425961fbf41a476` | No selected targets, incomplete test fixture |
| `ph-population-headless-a453a40501724906a45ed00851d54454` | Observed slide request, player died, incomplete |
| `ph-population-headless-46714be3a34e489a82a9ea2f7c80de78` | Closed doors, 31 passed |
| `ph-population-rendered-2addb2bfdd14492b9d3d272f18e9179e` | Closed doors, 32 passed |
| `ph-hit-awareness-20261220` | Direct Godot logs, final sensing `fix5`, Stealth `fix6`, movement `arrival` |

After child exit, all ten PH roots have verified input archives and
compaction receipts. They released 114 files totalling 3,076,731 logical
bytes. With the small script logs, 134 files (14,888,293 logical bytes)
remain for review. No copied project or export. The final rendered
junction manifest matches all 668 checked script, content, launcher
and junction test inputs. No unrelated run roots were inventoried.
