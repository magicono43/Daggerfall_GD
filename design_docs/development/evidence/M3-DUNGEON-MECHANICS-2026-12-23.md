# Dungeon actions and enemies

User follow-up before advancing [M3](../M3_WORLD_LOCATIONS_AND_TRAVEL.md).
Base f00ad78, following [automatic generation](M3-AUTOMATIC-DUNGEONS-2026-12-23.md).

## Cost plan before implementation

Build an occurrence index while deriving the selected layout, using the existing
block and geometry reads. Reuse the LOC mechanism and target registration for
solid objects, classify contact from MOVE and resolve only the triggered chain.
Use local spatial lookup for non-solid triggers. Per-frame polling of every
record or a physics callback on every marker would grow with the whole dungeon.
A fresh lookup across blocks on use would also lose placement identity for
repeated blocks. Scope transient state to the active visit and pending work.
SAVE must restore current facts without sending old consequences again.

Compare small and larger real grids via the existing input and assembly probes,
including admitted actions, actors, repeat reads and idle versus active work.
Previous headless input probe 26 measured 118/170/217 ms for five/eight/fourteen
blocks and 0.19/0.83/1.65 ms for detached reads before later border and motion
work. Use the stock composition probe when changing the catalog. Keep content
resolution at publication or preparation, with no per-frame catalog read.
Initial inventory is 75 domains, 97 resources, 40,697 records, including 92
NPC entries. No timing budget inferred from single machine observations.

## Evidence and authority

[LOC-015](../../design/systems/LOC/LOC-015.md), [LOC-016](../../design/systems/LOC/LOC-016.md)
and [LOC-019](../../design/systems/LOC/LOC-019.md) govern links, effects and
disclosure. The reference below is local DFU 1.1.1 under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts`.
[MIT attribution](../../../main_project/content/npc/DFU_LICENSE.txt) covers
reference-derived mappings. The original MAPS, BLOCKS, ARCH3D, TEXT.RSC,
SPELLS.STD, MONSTER.BSA, CLASSnn.CFG, texture archives and audio remain
external. The stock catalog contains definitions, dimensions and provenance.
No pixels or original binary records were copied into the game. No new
dependency or script execution capability.

- `Utility/EnemyBasics.cs`, `Game/Entities/EnemyEntity.cs` and the
  `API/ClassFile.cs` career fields supply health, armor, level, natural
  damage ranges, required metal, teams, spells, weight, corpse selectors
  and base attributes. The 18 class files use the HP field at byte 52.
  The original warrior and other delivered records retain their identities.
  The new creature appearances reuse the shipped classic profiles, including
  the male monk's shared 488 archive. The two dragonlings have independent
  definitions. Horse (unused) and city watch are outside this dungeon roster.
- `Utility/RandomEncounters.cs` and `Utility/RDBLayout.cs` supply encounter
  tables, including the separate underwater slots in table 19. Fixed
  placement uses the original low byte. Existing player-level, original
  LocationId, selection preference and visit rules remain in force. Original
  species positions replace the nearest-slot substitutions. Five underwater
  variants reuse the surface actor's visual, equipment, combat and corpse
  IDs. Each has its own submerged capsule and movement association.
  MOVE validates the whole submerged shape on construction and restoration.
  NPC checks the path against declared volumes. Spectral variants retain
  their weight and resistance. The original geographic site is the save
  identity. Source marker failures remain separate from eligibility.
- The stock composition audit initially caught invalid Sorcerer HP and
  a 64-entry generic helper default in the relevance adapter. The next run
  identified submerged zero-weight spectres with a knockback policy for
  ordinary animals. Corrected these at source. Audit 4 then reported exactly
  280 more records. NPC adds 41 triples, 5 submerged actor/body pairs and
  one population profile (92 to 226). NPC movement adds two policies (6 to
  8). Physical models (42 to 83) and corpse preparations (23 to 64) add 41
  each. Enemy attack profiles (12 to 43) and visual entries (4051 to 4082)
  add 31 each. Updated the reviewed counts. Audit 5 passed 11 assertions
  with 75 domains, 97 resources and 40,977 records.

- After the 41 new definitions were exercised, a content review found
  that the initial new keyed loadouts shared the Vampire or Warrior drops.
  Replaced these with the original mobile key and map chance and the two
  DFU potion stages. See the [loot provenance](../../../main_project/content/items/LOOT_PROVENANCE.md).
  Sorcerer follows the pinned `CastsMagic = false` entry. Spell users take
  the supported legacy grants and class tiers from `EnemyEntity.cs` via
  the existing stable spell IDs. The Seducer currently has the supported
  0x43 grant. Its other reference grant, 0x34, has no corresponding
  qualified tactical assignment here. Other class and species-specific
  powers, outfits and visual variants have limits below.
- Audit 24 confirmed that narrowing the scenario JSON diff preserved
  the published composition. Audit 28 identified exactly the additional
  14 ITEM profiles (138 to 152). After reconciliation, 29 passed all
  11 launch checks, **75 domains, 97 resources, 40,991 records**.
  The registry publishes the additions through existing DATA domains.

## Action and presentation rules

- [Compiler](../../../main_project/scripts/data/dungeon_program.gd),
  [LOC execution](../../../main_project/scripts/loc/dungeon_actions.gd)
  and [mod examples](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#action-overrides).
  The reference paths are relative to the pinned Scripts directory.
  `API/DFBlock.cs`, `Utility/RDBLayout.cs` and
  `Internal/DaggerfallAction.cs` supply the dispatch rules. Match each
  placement and record to the prepared source hash, outgoing target
  and bound geometry. The graph is per occurrence even in repeated
  blocks. Validate links before dispatch. Omit unqualified incoming
  paths and cycles. Reject an override with the wrong kind, missing
  target, unsupported parameters or unresolved requested spell.
  A full explicit mechanism layout continues to take precedence.
- Trigger 0 accepts linked actions only. Flags 2 and 6 accept direct use,
  5 a deliberate physical strike, 1 walking on, 3 walking into,
  8 direct/strike/walking into, 9 direct/walking into and 10 door use.
  The MOVE or physical owner must still be presenting the admitted
  request. The collision path matches `DaggerfallActionCollision.cs`
  directional input and 0.12 s interval. A local four-metre cell limits
  candidates before testing a flat volume, actual support or side contact.
  Direct and attack targeting of flats uses areas, separate from world
  obstruction. Idle standing sends no contact requests.
- Resolve successors first, except question success. Preserve existing
  groups, MOVE swept motion, obstruction and endpoint policies.
  Actions 1–8 use qualified translations/rotations and directional flat
  motion, including the guarded WHE and LID model rules and the earlier
  source speed envelope. Action 30 activates a chain. Actions 16, 17,
  18 and 20 lock, unlock, open and close/relock. The default lock strength
  for 16 is 16. `Internal/DaggerfallActionDoorSpecial.cs` establishes a
  1.5 s quarter turn for a non-door linked leaf, outside ordinary picking,
  bashing and spell targeting. A closing leaf waits for actual clearance
  to become solid. `Internal/DaggerfallActionDoor.cs` and DoorText supply
  the first-use warning logic and corrected or skipped 7700-series texts.
  The later legal trespass branch still belongs to LAW.
- Action 21 uses one combat draw for a nonconstant range every twentieth
  activation. Actions 22–25 use the raw axis or flat magnitude times level.
  Action 28 drains at least one magicka point. The reference Poison
  delegate (26) is empty. There is no invented poison type or dose.
  COMBAT and MAGIC submit current, attributed CHAR inputs and release
  delivery. Action 9 resolves the effective classic spell, with 21 further
  contacts before the next cast. Caster-only spells take effect directly,
  matching `Game/MagicAndEffects/EntityEffectManager.cs::SetReadySpell`.
  Released hostile spells use the normal flight, impact and defense owners
  with the player level, a start 40 source units above the pivot and no
  caster payment or practice. Touch becomes a ranged attack. A reflected
  shot has no living source to receive a return. Unsupported spell
  components stay subject to MAGIC compatibility.
- Action 11 uses the 8600 text range and a click-to-dismiss parchment.
  Action 12 uses 5400 plus index, the five reference alias sets, or
  replacement text and aliases. The input follows
  `Game/UserInterfaceWindows/DaggerfallInputMessageBox.cs` with a clear
  background at the top, 22-unit panel increments, a 12-unit vertical
  gap, the prompt marker, 20-character limit, IME handling and Enter.
  [The view](../../../main_project/scripts/ui/dungeon_message.gd) uses
  the stock pixel font, aspect correction and text fallback. Escape
  cancels. A wrong or stale reply cannot advance a link. An accepted
  reply releases the required prompt before dispatch on the next
  simulation step. The HUD is hidden during the question so a concurrent
  skill notification cannot obscure it. This is a project presentation
  choice after comparing captures 23 and 27.
- Action 31 sets a published classic boolean, also available as a guarded
  option on a switch or successful answer. `Game/Player/PersistentGlobalVars.cs`
  declares 64 initially false slots. The
  [QUEST owner](../../../main_project/scripts/quest/dungeon_flags.gd)
  assigns `packs/classic#global-00` through `global-63` to those indexes
  under [QUEST-020](../../design/systems/QUEST/QUEST-020.md). The write
  authority is the current occurrence during LOC execution. Writing true
  again is idempotent. A detached read requires the current session.
  Quest parsing, follow-up scheduling and conditional books remain separate.
- Action 14 sends the linked transform to WORLD and MOVE, preserving visit
  and facing with a 0.5 s motor hold. Gravity and support processing
  remain active. The player capsule can rise to clear support immediately
  below the exact anchor. No lateral search. An occupied exit commits
  neither placement nor knowledge. A successful route binds the two
  current segments and layout-space anchors. A changed support replaces
  the previous segment binding for that portal. The stock automap follows
  `Game/Automap.cs` and `Game/UserInterfaceWindows/DaggerfallAutomapWindow.cs`.
  It displays the purple markers only when both ends are disclosed.
  A left double click pans to the other endpoint over one second.
  The stock 1152 × 648 render was compared against the reference code
  and dimensions. No matched running DFU capture or audio timing
  comparison was available.
- [State lifetime and SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits).
  Keep the immutable program and local contact index only while needed by
  the layout. A processing guard exists only during current dispatch.
  Consume the answer once. Expire collision delays and landing hold in
  simulation time. Preserve counts and stable poses only as current
  gameplay state. Retire them on successful replacement. Knowledge
  follows map retention and story flags follow the character. No past
  strike, cast, prompt, roll, trip or teleport log is saved.


## Targeted checks

Windows, Godot 4.7.2 stable official ed1daf0bf. The rendered tests use
D3D12 Forward+ on Intel UHD Graphics 630 at 1152 × 648. The
`ph-crossing-v1` course uses a fixed 32-byte zero seed, DATA opening
clock, local classic Arena2, the pinned DFU reference and isolated
storage. Run numbers below identify the exact roots and reader inputs
in the ledger. The allowed sandbox certificate-store startup diagnostic
in headless logs is separate from game validation.

- Run 30 rebuilt the four example grids and passed 44 assembly checks,
  including the special leaf properties. Run 31 passed 113 checks with
  the stock Privateer's Hold exit, controlled MOVE steps across about
  3150 m of terrain and the real Castle Masterwing gate, entrance save,
  exit and exterior save. Run 34 passed 116 with installed changes and
  later loose overrides, including the stronghold table and the 1.8 m
  to 2 m exterior offset. The retained unpopulated flag state is
  compatible with the optional QUEST owner before the first flag write.
- [Action course](../../../main_project/tests/dungeon_action_cases.gd).
  Runs 32 and 39 loaded 31, passing 73 headless and 87 rendered
  assertions respectively. Controlled recall puts the player near
  authentic objects. The actual interaction ray, clicks, movement
  input, collision and effect delivery run through normal owners.
  Standing idle for four frames did not dispatch a trap. Stock had 46
  actors including two slaughterfish. The three walking triggers
  changed health from 45 to 43, magicka from 25 to 22, then applied
  Levitate (original spell 4) with 21 remaining cooldown activations.
  Run 37 (37 assertions) used a right-mouse weapon swing at trigger 8.
  One admitted strike opened six linked doors.
- The temporary obstruction at the exact exit prevented displacement
  and learning. With the obstruction removed, the same click took the
  player from (34.6, 13.72, −14.85) to (36.8, 45.71, −15.2), raising
  the capsule slightly above the anchor at Y = 45.575. One route was
  learned. The visit was preserved. Motion resumed after the landing
  hold. Both rendered courses had one disclosed connection on landing.
  The camera check explicitly discloses both segments to isolate
  display and input. V opened the map. Double-clicking a purple marker
  moved the camera to its partner. Checked the stock map against the
  DFU source and reviewed the modded question and landing captures.
- Run 35 loaded 34, passing 110 rendered assertions. It had 49 actors.
  Typing “two” left the locks closed. “OnE” opened all six, setting
  flag 42. The later loose multiplier 7 won over the installed 5
  (45 to 38 HP). Drain took magicka to 22. The hostile Wizard's Fire
  replacement (7) released and hit once for four more damage with
  no additional player charge. The origin overlaps the player in this
  case. This is not evidence of a long-distance missile trajectory.
- Runs 33 and 36 restored 32 and 35 in independent processes, passing
  38 and 39 assertions. Route, door poses, charges, pools and the
  modded true flag survived without replay. The action course also
  rejects unrequested effects, a forged route and an invalid charge.
  Run 38 passed 69 input checks including occurrence binding, guarded
  edits, alias and flag compilation, unknown and malformed controls,
  bad required links, a cycle and changed map binding.

### Iteration notes

Run 6 timed out after a script parse error from a shadowed variable.
The child exited. Fixed and repeated the input probe. Run 9 identified
a missing submerged restoration rule. Runs 11–14 exposed missing target
metadata on flats, the trap cast entry and cost metadata, magicka
ownership, and approach, landing and route validation issues. Runs
15–16 were the first passing action and continuation pair. Runs 17 and
19 had fixture type and expected-kind mismatches after JSON conversion
and riddle replacement. Runs 18 and 20 corrected those. Run 20 reported
an edit to the separate action course during execution. That selector
did not execute the edited course and later run 38 covers the input
checks. Run 22 used direct text insertion which did not emit a draft
update. Real keyboard events in 23 exposed an overlapping skill popup.
Run 27 checked the corrected view and hostile effect, then 35 repeated
with the final loot catalog and map work. Reused 31 and 34 for reader
tests as their role is the untriggered entrance. The later strike test,
alias trimming, repeat-route replacement and invalid mod-kind
validation do not change those entrance generations. Run 39 exercises
the stock actions and rendered map after the last input changes.


## Work and scaling

Times below are single local samples in microseconds. Runs 1 and 7
share stock input and capture settings. Run 38 has installed and loose
contributions. Its timings describe a different input. First derivation
includes classic input resolution. Repeat reads are detached reads from
the prepared layout.

| Blocks | Before, run 1 first / repeat | First implementation, run 7 first / repeat | Modded, run 38 first / repeat |
| --- | --- | --- | --- |
| 5 | 134490 / 307 | 127332 / 241 | 121928 / 290 |
| 8 | 202058 / 1042 | 185505 / 1137 | 182508 / 920 |
| 14 | 248353 / 2010 | 237015 / 1932 | 232162 / 2083 |

Run 30 measured the following real assemblies. The operation counts
come from run 38. Marker counts describe opportunities before spawn
eligibility and physical clearance.

| Classic place | Blocks | Assembly µs | Instances / bodies | Enemy / treasure markers | Operations | Pending known actions |
| --- | --- | --- | --- | --- | --- | --- |
| 04131 | 5 | 324313 | 124 / 27 | 16 / 1 | 0 | 0 |
| 04311 | 8 | 907144 | 552 / 108 | 68 / 19 | 16 | 0 |
| 04467 | 14 | 1332898 | 989 / 193 | 120 / 36 | 43 | 1 |
| 08437 | 16 | 1552464 | 1304 / 241 | 159 / 21 | 80 | 13 |

The previous generation evidence had 0 / 13 / 21 / 75 pending known
actions. Run 8 had 0 / 0 / 1 / 17 before special leaves. Each of the
three walking tests in 32, 35 and 39 examined one nearby candidate and
found one real contact. Idle four-frame checks had no contact queries.
The local index trades visit preparation and memory for these bounded
lookups. The additional 294 catalog entries are published at startup.
No speedup or frame budget inferred. First-use geometry, very dense
contact regions, many simultaneous movers and long flights remain
performance risks beyond these observations.

### Moving contacts and the W0000002.RDB trapdoor

Review found that indexing a moving trigger solely at its start could
drop a contact more than a cell away. Prepare the complete linear
extent or bound the circles swept by the rotating corners around the
actual pivot. Use the placement basis for translation and the current
world-space flat for MOVE's narrow contact. A shifted-layout fixture
covers the original position, empty path, restored 12 m endpoint,
rotating flank and rotated lift. Runs 40 and 41 passed all 53 checks
in each mode. The new headless assembly times were 307145, 950614,
1369116 and 1495412 µs for the same four layouts and unchanged body
and instance counts. These times precede the guarded frame correction.

A new stock click on placement 6, record 71 moved the flat by 0.8 m.
Run 42 exposed a real obstruction missed by the previous entrance and
geometry checks. Linked trapdoor 154 could not start rotating. Run 43
sampled the actual sweep shapes from angle zero to full travel in 90
increments. Only fixed frame 171 was hit, including at both endpoints.
In W0000002.RDB, model 54001 spans 3.2 by 0.2 by 3.2 m in model 67329's
frame. The [block rule](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#trapdoor-and-frame-contacts)
expands into LOC's existing explicit rotation exceptions at each
occurrence. Both record and resource hashes of both models must match.
External changes keep their ordinary collision. Player, actor, other
scenery and translation sweep checks are unchanged. Other unreviewed
frame overlaps may still obstruct mechanisms elsewhere.

Run 44 reconfirmed 75 / 97 / 40991 and 11 passing stock launch checks.
Run 45 passed 74 installed and loose input checks, including matched,
self-referential, cleared and changed-mesh contact cases. The new
mechanism definition invalidates the earlier entrance generation for
new play checks. Run 46 generated a new one, passing 113.

Runs 47 and 48 passed 80 headless and 94 rendered checks respectively.
The trapdoor reached its end pose with no obstruction or pending chain.
Run 49 restored the result in a new process (41 checks). Despite the
correct physics, comparing the rendered captures in 48 revealed that
the skull graphic stayed at the wall. The area and fallback Sprite3D
were bound to the mover but an AV profile could supply a separate
billboard. The [AV view](../../../main_project/scripts/av/world_billboards.gd)
now accepts a changed local anchor by placement ID. It updates the
independent sprite or marks one current batch member for submission.
The layout holds the binding until retirement. View replacement retains
current placement. There is no movement scan or new SAVE component.

The AV-only change did not invalidate run 46's entrance. Run 50 used
that entrance and passed 95 rendered assertions. Reviewed
`chain-start.png` and `chain-end.png`. The skull visibly moved up the
wall, matching the target's 0.8 m change. All three walking contacts
still inspected one candidate apiece. Run 51 read 50 in a new process
and passed 42 assertions including the graphic, trigger and linked
rotation endpoint. The earlier installed and loose play evidence
predates the frame correction. Only the separate modded input checks
were repeated with the new rule. The riddle, flag, damage and spell
code exercised in 35 and 36 is unchanged. Those generations remain
evidence for their own inputs only.

Run 52 passed 55 geometry checks with the final rule and view binding.
All four layouts retained their previous instance, body and pending
counts. Final assembly times were 316302, 912649, 1370887 and 1558112 µs.
The Castle Masterwing test measures its sweep witnesses separately
from the assembly timing.

## Remaining limits

- At 04467 an exceptional raw axis 10 remains pending. At Orsinium
  (08437) four Dialogue actions (29) lack a DFU dispatch delegate,
  two LockDoor actions (16) are on TRP model 54000 with no door
  component, four motions have non-enum axes (12 twice, 11 and 21)
  and three incoming controls depend on unresolved records. Retain
  original parameters, addresses, links and provenance for diagnosis.
  DFU's general zero-vector default and the TRP axis 13 negative X
  magnitude 400 special case do not authorize guessing these motions.
  Unknown classic records stay non-executing and do not block structural
  import. Pending controls can affect progress. No guarantee all routes,
  puzzle chains or objectives can be completed.
- Action 26 matches DFU's empty Poison delegate. This adds no new disease
  or poison model. The story flags do not implement general quest scripts,
  campaign state or LAW consequences of trespass. Class enemies share
  the supported Warrior outfit and ammo choices. Special attacks,
  transformations, tactical spell choices and class-specific variants
  are not exhaustive. The focused tests do not prove all enemy, surface,
  water, projectile, message, story and save combinations. Alternate
  classic editions, every original text resource and matching live
  DFU presentation remain unverified.
- Comprehensive dungeon atlas and progress qualification, wider
  regression and integration, stress, performance and platform sweeps
  and Windows debug and release export builds and qualification are
  **deferred, awaiting explicit user instruction and authorization**.
  User review, parent implementation gates and M3 remain open.


## Run ledger

All roots are under `main_project/tests/`. H and R refer to independent
headless and rendered commands. For each RDB selector use
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-inputs`
with the indicated mode and focus. For a reader add `-ReadRun` with the
indicated input run directory. Roots are
`.checks/ph-crossing-headless-<suffix>` and
`.checks/ph-crossing-rendered-<suffix>`. Stock launch uses
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and `.runs/launch-audit-headless-<suffix>`. A failed row records an
attempt only. Results, logs, input identities and archive inventories
are local ignored evidence.

After the child processes exited, compaction retained 642 files
(59.332 MiB logical) in these 52 roots, including 52 PNG captures
and 51 recoverable input archives. For a compatible cold reader,
verify the writer's `fixture-user.zip` hash in its `dungeon-cleanup.json`
and extract into that writer's disposable `user` folder. This was
done for run 31 to supply run 42. All ten files were rechecked against
the archive and their restored copies removed after the reader exited.
The separate
`.checks/m3-actions-1250` retains the parse log, owned-root list
and cleanup helper. Removed current-run caches and expanded fixture
storage after containment, activity and archive checks. No historical
root or global allocated-size inventory.

| Run | Mode | Selector | Reader input | Root suffix | Passed assertions |
| --- | --- | --- | --- | --- | --- |
| 1 | H | rdb-inputs | — | `c981ea1e1c884e2586ef2ab8f09f765e` | 25 |
| 2 | H | stock launch | — | `499fa9792e3242aabd3b520406644a9d` | failed |
| 3 | H | stock launch | — | `5f82c37ef2194de6a7818a1c0fc9d88c` | failed |
| 4 | H | stock launch | — | `4f265a1a1b4e41cb8f358aa287719147` | failed |
| 5 | H | stock launch | — | `df554964ecc14ddcb213f3ae7ddb4a3f` | 11 |
| 6 | H | rdb-inputs | — | `3f1205bb97654fa99cbeb49c4181b880` | failed |
| 7 | H | rdb-inputs | — | `9197f7aedb2c41a9b15260caacd7535f` | 30 |
| 8 | H | rdb-geometry | — | `461601b89d804513b8babeed5f76c4ca` | 42 |
| 9 | H | rdb-play | — | `21eac9b246134537a55a7807589213ea` | failed |
| 10 | H | rdb-play | — | `99dc20a8b67b4d3b89739abe0df198ad` | 113 |
| 11 | H | rdb-actions | 10 | `e029c1f701bd4bd6bedc3bc74f8d92ca` | failed |
| 12 | H | rdb-actions | 10 | `832765ff02ea4fc6ad98960370edcb8b` | failed |
| 13 | H | rdb-actions | 10 | `967b90a7a0c1481891370bac0eb47e8c` | failed |
| 14 | H | rdb-actions | 10 | `e61d7b8270bb48d986f8c56c1b83aa23` | failed |
| 15 | H | rdb-actions | 10 | `a412935fbe2e45f0b4852383ad1efa09` | 66 |
| 16 | H | rdb-continue | 15 | `d27202ab4fe44338af67f379a0c84946` | 37 |
| 17 | H | rdb-mod | — | `f6372e4b9c414d56bc4e8416ee18b2c7` | failed |
| 18 | H | rdb-mod | — | `6c5cc1c90a6142419ca00297fd4b2e9d` | 48 |
| 19 | H | rdb-mod | — | `e8be61f016ad4cebb0ead267802bd725` | failed |
| 20 | H | rdb-mod | — | `6efa47fcb50645babc8097351c401d9c` | 49 |
| 21 | H | rdb-mod-play | — | `4ff51cceea48418885f5677d5abb0d43` | 116 |
| 22 | H | rdb-actions | 21 | `709c60b68c6f4782a3269b34df649649` | failed |
| 23 | R | rdb-actions | 21 | `329f96ccce8f48b48d000bd774828345` | 94 |
| 24 | H | stock launch | — | `f91b41c0d7cf40739506fc5ad7979820` | 11 |
| 25 | H | rdb-mod | — | `e67c13adf3a342caac4ced1b220aa665` | 49 |
| 26 | H | rdb-mod-play | — | `eae88657f87d4e2594667bc400842e5a` | 116 |
| 27 | R | rdb-actions | 26 | `242fd5637e9d41c89ab9ef187e0e6902` | 99 |
| 28 | H | stock launch | — | `297649779d574cd9bf64cad7a978bf97` | failed |
| 29 | H | stock launch | — | `4db78fcb6ed94099ad73a580bb8d0d36` | 11 |
| 30 | H | rdb-geometry | — | `ab1418f192da4c31b07d76d74eba7868` | 44 |
| 31 | H | rdb-play | — | `425b8b5cfd374fc0b605dd71fdbc776c` | 113 |
| 32 | H | rdb-actions | 31 | `d171f06308244295b3f20a4b76dd79dd` | 73 |
| 33 | H | rdb-continue | 32 | `f9eb0e772216408c8772fad25ce550dc` | 38 |
| 34 | H | rdb-mod-play | — | `65bf35fabbc8444ba352ef105be1956b` | 116 |
| 35 | R | rdb-actions | 34 | `21a8893d522b4c3898d0aef3f3421754` | 110 |
| 36 | H | rdb-continue | 35 | `c0efa935b0f14d839aaa09cfaef35a00` | 39 |
| 37 | H | rdb-strike | 31 | `d49ddf0ca07b4091b8fbf0e41ce92780` | 37 |
| 38 | H | rdb-mod | — | `0e7635c012f5411dbc5ec43e067f072f` | 69 |
| 39 | R | rdb-actions | 31 | `cbd1f88e75534a7aa2050daf3b6314f4` | 87 |
| 40 | H | rdb-geometry | — | `14191ca9e6244eeeb15feaa28d6555b1` | 53 |
| 41 | R | rdb-geometry | — | `7b6121eead44407cbb88cf30baa06b44` | 53 |
| 42 | H | rdb-actions | 31 | `c5df4b85147144d3a1d42134c87ce935` | failed |
| 43 | H | rdb-geometry | — | `f048328c78aa46b4a272d0bea368c3f1` | 53 |
| 44 | H | stock launch | — | `96aea6aec76643c4aa38fb09ea0e59d9` | 11 |
| 45 | H | rdb-mod | — | `e22686f00aa647b09199c156374e608b` | 74 |
| 46 | H | rdb-play | — | `5dbf1d50f0914c96bc5fd493445006e3` | 113 |
| 47 | H | rdb-actions | 46 | `af6b4a640fef4d97b155c8d120d4e4f9` | 80 |
| 48 | R | rdb-actions | 46 | `43dc3adef5ab41c7bee873f5eb72cc22` | 94 |
| 49 | H | rdb-continue | 48 | `a0e95666eedc40c6a86a6f66d2c2e370` | 41 |
| 50 | R | rdb-actions | 46 | `fdbaa9bcfa8f4a94b07798bd9cbcca3f` | 95 |
| 51 | H | rdb-continue | 50 | `d131df36eb694638a1f7723caee567fd` | 42 |
| 52 | H | rdb-geometry | — | `7ec714c9e9754d78b80e436fab362aeb` | 55 |

The final whitespace checks included the untracked scripts and evidence.
All ten changed JSON files and nine JSON examples in the crossing guide
parsed. All 41 changed local links and anchors resolved. Each ledger
suffix matches one of the 52 current run roots.
