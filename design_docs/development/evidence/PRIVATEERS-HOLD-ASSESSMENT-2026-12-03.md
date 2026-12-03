# Privateer's Hold — source assessment and review evidence

User request: accept P5 and the completed Persistent Playable Build Plan, then
identify the missing implementation/integration/polish needed for the entire
starting dungeon before further milestone progression. See
[acceptance](M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md) and the proposed
[PH-01–PH-30 review list](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

Started **2026-12-03 09:16:00 EST (UTC−05:00)**. Initial inspection estimate:
60–90 minutes. Starting HEAD `7e8ca2fa028361f2a875500750dbd81da2637d6b`, clean.
No production gameplay implementation, milestone progression or agent dispatch
is authorized by this investigation.

## Evidence and method

The pinned reference is `reference_material/daggerfall-unity-1.1.1-cve-2025/`
(DFU 1.1.1, existing MIT attribution). Classic data is the user's external
read-only installation at `C:/Games/Daggerfall/arena2`. The
[current layout profile](../../../main_project/content/layouts/profile.json)
provides stable identities. The dedicated
[read-only observer](../../../main_project/tools/observe_privateers_hold.py)
reads only this location's selected MAPS entries and five selected RDB payloads;
it does not decode/qualify the whole corpus or allocate new IDs. Entire MAPS/
BLOCKS file hashes are checked against the existing profile before and after
the bounded observation to establish source identity/coherence, not as a new
full-corpus qualification. All source payload bytes remain external.

Reproduce from the repository root with the existing Python runtime:

```text
python main_project/tools/observe_privateers_hold.py C:/Games/Daggerfall/arena2 ABSOLUTE_NEW_OUTPUT.json
```

The absolute output must be a new file under `main_project/tests/.checks/`;
external/reference source directories cannot be output destinations. The preserved
[inventory](PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.inventory.json) includes observer,
profile, source-file and selected-entry/block hashes; each relevant record carries
placement/block/record ID, original address, position and raw action/resource
selectors. No new library/native adapter is needed. The observer is investigation
support, not a production dungeon importer or a substitute for DATA validation.

Public walkthrough search was attempted as supplemental orientation. UESP and
Fandom page reads were unavailable; search snippets, online/multiplayer remakes
and unverified guide statements were not used to set the record counts or
mechanic requirements. The substantive findings below come from the pinned
local source/data and current project interfaces. No original executable was run.

## Dungeon identity, layout and population

MAPS identifies `place-04310`, region 17, ordinal 179, location ID 50049,
map ID 187853213 and **HumanStronghold /2**. The five placements are central
S0000999.RDB with B0000009/6/3/12.RDB at native grids (−1,0)/(0,−1)/(1,0)/(0,1).
Totals are **365 model instances /137 distinct model IDs; 186 flats; 71 lights**.
Source grid values are not Godot world directions; retain the approved frame
conversion. Current M2 selects only the central placement and registers a bounded
102-model/30-texture-archive inventory. The additional 35 unique model selectors
and their resolved textures/resources need qualification for the full layout.

| Fixed marker type | Classic mobile ID | Source count |
| --- | --- | --- |
| Rat | 0 | 8 |
| Imp | 1 | 3 |
| Giant bat | 3 | 6 |
| Orc | 7 | 1 |
| Skeletal warrior | 15 | 3 |
| Thief | 138 | 3 |
| Archer | 141 | 1 |

These **25 fixed markers** all occur in the central block. Another **17 editor
199/15 random markers** occur in the border blocks. There are eight **199/19
random treasure markers**. Other editor selectors include entrance 199/8, start
199/10, quest 199/11 and quest-item 199/18; those last two do not authorize
invented quest actors/items. No fixed-treasure archive216 flat was observed.

Source trace:

1. [DaggerfallDungeon.LayoutDungeon](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallDungeon.cs)
   walks every selected MAPS block, supplies dungeon type/starting-block/context,
   positions it, extracts markers/water metadata and later removes overlapping
   door candidates. This is why “one central RDB loads” does not establish the
   whole dungeon's connection/door/activation readiness.
2. [GameObjectHelper.CreateRDBBlockGameObject](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/GameObjectHelper.cs)
   calls base layout → action doors → lights → flats → fixed/random enemy
   construction → action linking. Those consumers are separate responsibilities.
3. [RDBLayout.AddFixedEnemies/AddFixedRDBEnemy](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs)
   selects editor record16 and uses the low eight bits of FactionOrMobileId
   (the raw magnitude byte) for the classic mobile ID. The raw sound byte also
   carries spawn-distance metadata; copying an image position into a generic
   capsule is not qualified placement. Types, body clearance and activation
   remain actual provider work.
4. `AddRandomEnemies` selects editor record15. Its classic path seeds from the
   location ID and uses `ChooseRandomEnemyType`, entry level and slot/land/water
   policy; its alternate path uses power/variance. Approved project LOC-013 uses
   imported dungeon-specific selection by default. The pinned
   [HumanStronghold table](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RandomEncounters.cs)
   contains Warrior, Rogue, Rat, GrizzlyBear, Archer, Nightblade, GiantBat,
   Spellsword, Centaur, Knight, Barbarian, OrcWarlord, Wraith, OrcShaman and Vampire
   (including repeated weighted entries). This assessment does not roll a visit,
   certify all 42 markers active simultaneously, or require every high-level
   outcome for an explicitly bounded level-one review. The future assignment
   must close its selected candidate set without silently changing that policy.
5. `AddFlats` routes editor199/19 to `AddRandomTreasure`; archive216 would route
   to fixed treasure. Current ordinary corpse retrieval/ITEM custody is a
   reusable foundation, not a ground-treasure placement system already integrated
   with these eight markers.

## Doors, mechanisms and unknown action

The 58 DOR model records are 21 central and 6/10/11/10 in the four border
placements. Counts are raw tagged records, not certified distinct runtime doors.
DFU `RemoveOverlappingDoors` checks exit collections and door proximity, whereas
the project uses explicit validated door relationships. Do not copy DFU's
proximity heuristic as an unreviewed identity-remapping policy.

The central `placement-00001/record-00284`, address17128, model55005/DOR,
has raw `trigger_starting_lock = 16 (0x10)`. DFU `AddActionDoor` indexes
`lockValues[raw >> 4]`, so this maps to **2**, not difficulty16. The source raw
field, selected interpretation and replaceable project policy must remain distinct.

All action resources below are in S0000999.RDB /placement-00001. Non-negative
targets identify original object addresses within the source block.

| Stable record /address | Model or flat | Raw action | Raw axis /duration /magnitude | Target record |
| --- | --- | --- | --- | --- |
| record-00102 /12767 | 58008 /R1X | 0 /None | 0 /0 /0 | −2 sentinel |
| record-00230 /27861 | 41042 /XXX | 8 /rotation | 4 /34 /472 | −2 sentinel |
| record-00231 /27790 | 41020 /XXX | 30 /activate | 0 /0 /0 | record-00230 /27861 |
| record-00301 /32273 | 61027 /C0Z | 8 /rotation | 5 /18 /144 | record-00304 /32083 |
| record-00303 /32131 | 41123 /XXX | 1 /translation | 4 /104 /224 | −2 sentinel |
| record-00304 /32083 | 72019 /LXG | 1 /translation | 4 /104 /224 | record-00303 /32131 |
| record-00371 /19568 | 206/2 flat | **27 /unknown, non-executing** | flat flags3 /magnitude4 /sound31 | raw −2 retained |

The known executable graph is `00231 → 00230` and
`00301 → 00304 → 00303`, subject to approved trigger/milestone rules and actual
owner integration. There are no exceptional rotation/translation axes in these
records. Five known nonzero model actions exist; code0 is not a missing sixth
mechanism to invent. Unknown27 neither executes nor supplies executable outgoing
links, and does not block structural import under standing policy.

DFU trace: `RDBLayout.AddActionModelHelper/AddActionFlatHelper` → `AddAction`
creates the component and link metadata; `LinkActionNodes` resolves addresses;
[DaggerfallAction](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallAction.cs)
accepts triggers and dispatches action functions/tweens. Its `Duration` is
`ActionDuration /20f`: the observed nonzero duration values correspond to
1.7 /0.9 /5.2 seconds in that source. The project's validated coordinate/clock
and approved trigger/repeat/support policies govern the recreation. Do not copy
Unity transforms, tween callbacks or source axis signs into authoritative MOVE.
DFU saves through SerializableActionObject/SerializableActionDoor; the recreation
needs current LOC/MOVE owner snapshots, not replay of those activations.

The pinned [tutorial](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Quests/_TUTOR__.txt)
describes the entrance cave's brick-wall door, a lever beside a throne that raises
it as an elevator, and activation of a stone arch to leave. It supports those
player-facing requirements. Assigning every model in the source graph to its
visible part and naming every optional room still requires reference-view/route
work under PH-01; no model-name guesses are presented as runtime observation.

## Actual enemy behavior beyond different sprites

[EnemyBasics](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/EnemyBasics.cs)
describes imps as Flying and defines material eligibility, sound, art, corpse,
stats and animation data. Giant bats also need their actual flying behavior.
The current `actor_placement.gd` explicitly supports dry ground and
`m2_encounter_facts.gd` supplies ground movement with no executing door/hazard/
spell/climb owners. That is a concrete integration limit, not a generic quality
judgment about the existing rat.

[EnemyEntity](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Entities/EnemyEntity.cs)
declares `ImpSpells = {0x07,0x0A,0x1D,0x2C}` and selects it in `SetEnemyCareer`'s
monster spell setup. Merely preserving those IDs, or ignoring them and retaining
melee, is not caster readiness. Resolve actual definitions/delivery/effects under
the approved MAGIC/COMBAT contracts. Selected random caster classes require the
same real provider boundary.

[FormulaHelper.OnMonsterHit](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Formulas/FormulaHelper.cs)
has rat and giant-bat disease branches. It uses 5% and 2% rolls respectively with
the Plague/StomachRot/BrainFever list; its comments explain the rat list differs
from classic's plague-only baseline. This is exactly the kind of coherent,
replaceable source choice the standing policy permits. It is not a reason to
ask permission per numeric correction. Enabling disease still requires real
admission/defense/incubation/lifetime/restore ownership; no new implementation was
authorized here.

Existing `content/npc/classic_visuals.json` contains `classic-0/1/3/7/15/138/141`.
Therefore new monster artwork/decoders are not automatically required for the
seven fixed types. Definitions, source/body/movement/combat/sound/corpse binding
and full-scene qualification are the missing integration. Random outcomes expand
the candidate set and need their own checked art/body/capability closure.

## Explicit non-requirements and remaining unknowns

The observed start199/10 metadata has sound0 and magnitude0. The project/DFU
interpretation produces the dry/no-water sentinel10000; border blocks have no
additional start-water markers. Known inspected action codes do not include
damage, poison, teleport or cast-spell operations. This supports leaving broad
swimming, water simulation and a generic trap/teleport catalogue out of the PH
critical path. It does not interpret unknown27, declare fires hazardous, or prove
that every environmental interaction has been qualified.

The current arrival policy deliberately uses DFU north-facing as an authorized
baseline difference. Original-executable facing was not verified and is not
reopened by this assessment. The existing exterior return projection provides
context, not certified exit geometry/traversal. A real bounded exterior landing
needs actual WORLD/LOC/MOVE providers; the complete M3 world/campaign is separate.

Open work includes room/branch reference annotation, connector/overlap/exit-surface
matching, actual physical placement/AI, selected random-population closure, resource
and lighting qualification, exact visible mechanism-part mapping, enabled loot
families, effect/caster readiness, native participant coverage and human feel/UX
results. These are named assignments or review choices in the main list, not
unreported PASS results.

## Existing foundations and unfinished implementation mapping

Source inspected: current `m2_entry_provider.gd`, `native_local_provider.gd`,
`m2_encounter_facts.gd`, dungeon assembly/geometry/markers and actor placement,
NPC construction/movement, current scenario/archetype/movement/visual data,
SAVE/AV contracts and accepted component/P1–P5 evidence. Current source points
are summarized in the [audit](PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.audit.json).
The source/record inspection did not rerun old component courses.

Approved LOC-013 already specifies fixed/imported-random assignment and successful
reentry reset while preserving a native-loaded visit. LOC-015/016/017 and MOVE-021
govern mechanisms/doors; LOC-018/019 govern discovery/notes; CHAR-021/CORE-019/TIME
govern rest. Current IMP-042/041/039/040 and some map/MAGIC/environment contributions
are scheduled later and not generally dispatchable. The PH proposal identifies
bounded contributions to consider bringing forward; it does not waive their
prerequisites or approve a new mechanism, rest, reset or magic design.

## Separately requested unfinished-prerequisite check

The user additionally asks which features require other implementations, then
clarifies: show **unfinished implementation only**; all designs are approved.
The [dependency matrix](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md) therefore
omits approved-design status and completed foundations from blocker columns.
It distinguishes full-task hard prerequisites from real-provider integration
and smaller PH contributions, with transitive detour examples.

Current task-card prerequisites were read for the relevant later-task closure
and compared with the explicit dependency table. Important results: 025 and 033
have no unfinished hard implementation prerequisites; 033→058 unlocks the current
full 042/041/039 paths, 034 follows 033/058, 026 follows 025/057, and full 040/037/036
pull in much larger property/economy/campaign chains. Rest039 names ambient049 as
a later integration, while the hard edge is 039→049; this is not a hard cycle.
Open acceptance paperwork alone is not labelled unfinished implementation.

## Verification, cleanup and finish

This is source/data investigation and documentation validation only. The final
observer matches the pinned profile's MAPS/BLOCKS hashes before/after; it reads
three selected MAPS entries and five block payloads. It retains no source-byte
copies, build/export or runtime cache. Compact observational scripts/reports under
`.checks/privateers-hold-assessment/` remain as reproducible research evidence;
the maintained observer and final inventory are committed-review candidates.
No `.runs` inspection, engine playthrough, corpus qualification, broad regression,
comprehensive checkpoint, export, external mutation, commit or branch operation
was performed. Comprehensive checks/exports await explicit user scope authorization.

Source/document checks passed: observer syntax; pinned source/profile identity;
all five profile record-count agreements; source model/flat/light/enemy/treasure/
door summaries; known graph targets/axes; relevant task-card/graph prerequisite
agreement; **30 unique PH review IDs** and **87 new/current Markdown links**;
`git diff --check`. See the adjacent audit for hashes and the unfinished-only
dependency snapshot. This is source/document validation, not gameplay tests.
Production GDScript/content were unchanged. Only acceptance/planning/evidence
files and a read-only research observer were added/updated. Changes remain
uncommitted for the user's review.

Completed **2026-12-03 09:45:46 EST (UTC−05:00)**; elapsed **30 minutes**.
The original estimate was conservative; the bounded source observation and
current dependency metadata were sufficient without launching a gameplay course.
