# Dungeon follow-up • December 23, 2026

Requested follow-up to [generated dungeon mechanics](M3-DUNGEON-MECHANICS-2026-12-23.md).
Starting point 7baecf8. User review and M3 remain open.

## Plan and comparison

Trace the known exceptional RDB actions through layout preparation, LOC
interaction, MOVE and native reconstruction. Retain the source bytes,
required references and separate axis diagnostics. Keep idle costs bounded
by preparing per occurrence, resolving story predicates only at activation,
and following the existing trigger index. Compare the prior 5/8/14/16
block assembly costs of 316302/912649/1370887/1558112 µs, 27/108/193/241
bodies and 0/0/1/13 unbound actions with the same geometry selector.
The old 16-block diagnostics are from the prior run 45 and the timing
baseline from 52. Use the ordinary stock publication audit for changes
to DATA. Reuse the existing command, effect admission, class equipment,
visual and load/save providers.
Keep class selection at construction, creature hooks on actual positive
contacts and any changing actor state with its existing owner. Check the
additional work at the specific changed boundary. No global polling or
repeated full-catalog reads. Use the prior action course to compare
active contacts and idle behavior. Full atlas checks and exports stay
deferred, awaiting explicit user instruction and authorization.


## Source decisions

The pinned DFU 1.1.1 source is a behavioral reference under the MIT
[license](../../../main_project/content/npc/DFU_LICENSE.txt). All changes
are project-authored code and replaceable data. The player's Bethesda
BLOCKS.BSA, MAPS.BSA, MONSTER.BSA, SPELLS.STD, TEXTURE.284 and other
classic assets remain read-only and external.

* `Utility/RDBLayout.cs` resolves rotation axis 13 on TRP to classic
  NegativeX with magnitude 400. Unrecognized vectors otherwise stay zero.
  `Internal/DaggerfallAction.cs` starts successors even without a delegate.
  Dialogue 29 has no delegate, and locking scenery without a door component
  changes no lock. Preserve those differences as named reference cases.
  Preserve duration/20 seconds for a zero vector, with the usual short
  contact debounce. A real moving member still requires a checked model,
  guarded mesh, valid link graph, cardinal axis, amount and speed envelope.
  No unrecognized opcode is executable. Original axis diagnostics and
  pending qualification are separate from a resolved visit.
* `Game/Questing/Task.cs` checks global booleans. The optional
  [occurrence condition](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#action-overrides)
  reads the existing QUEST-020 flag, including a false requirement.
  Check the entire linked segment before any of its consequences. Read
  again on entering the next segment after a riddle. A flag remains a
  character fact. It does not certify a quest objective. No new UI.
* `Game/Entities/EnemyEntity.cs` and `Game/Items/ItemHelper.cs` use
  the common class equipment variants. The Orc Sergeant selects variant
  1. The stock coating map now covers all human classes and eligible
  monsters, with the Assassin at 60% and other eligible users at 5%
  starting at player level two. Keep ITEM custody and one-use coating
  consumption. Reuse the existing supported item pools and native equipment
  decisions. These are still project approximations of classic item rolls.
* `Game/Formulas/FormulaHelper.cs` supplies the Zombie/Mummy 2%/5%
  disease list C branches, Spider and Giant Scorpion free Spider Touch
  (66) and Lamia/Nymph fatigue damage. As with the existing rat contact
  COMBAT selects per positive component. MAGIC delivers to that recipient.
  A touch uses the attacker's level, existing timed effect and defenses,
  without another spatial target search or spell-point debit. A contact
  drain converts displayed points to CHAR internal units once. The existing
  unsupported NPC fatigue depletion boundary applies. CHAR and the
  resource owner settle an actual player collapse before COMBAT resumes.
  Keep the request only through its consumer's acknowledgement and release.
* `EnemyEntity.SeducerSpells` includes legacy 52 and 67. Type 11,
  subtype 8 resolves to the existing Transfer Health effect, alongside
  Energy Leech. Use existing NPC tactics, spell costs and MAGIC effects.
  `Internal/DaedraSeducerMobileBehaviour.cs`, `Internal/DaggerfallMobileUnit.cs`
  and `Utility/EnemyBasics.cs` govern the transformation trigger, 6 fps
  sequences and player-facing form. NPC counts eligible target time once per
  interval. After the change MOVE permits air segments for that same
  capsule and sensing excludes infighting. The new policy retains the
  project's physical dimensions, dry air route checks and attack timing.
  `Internal/Base/MobileUnit.cs` switches a completed Seducer to flight,
  four-frame spell animation and winged corpse art. New sequences use
  existing external image references. The separate corpse image targets
  TEXTURE.400 record 5 with the archive guard and pixel scale from the
  classic header (107 × 49, scale −70 on both axes, 1.95 × 0.90 m).
  NPC captures the selected variant before movement releases the clock.
  Keep that value for the lifetime of the death. See the
  [mod guide](../../../main_project/content/npc/README.md#creature-strikes-and-the-seducer).


## Focused evidence

On Windows, Godot 4.7.2 stable ed1daf0bf, executable SHA-256
`c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643`.
The launch, crossing and conditions tools kept their own input
identities and fixture settings. The conditions fixture uses the DATA
opening clock and a fixed 32-byte zero seed. Tests used disposable
storage. No reference, engine or external game data was edited.

| Blocks | Prior headless µs | Run 1 headless µs | Run 13 rendered µs | Bodies | Pending known, prior → now | Named DFU cases |
| --- | ---: | ---: | ---: | ---: | --- | ---: |
| 5 | 316302 | 320019 | 398877 | 27 | 0 → 0 | 0 |
| 8 | 912649 | 934589 | 1336694 | 108 | 0 → 0 | 0 |
| 14 | 1370887 | 1454442 | 1766714 | 193 | 1 → 0 | 1 |
| 16 | 1558112 | 1529478 | 2072122 | 241 | 13 → 0 | 10 |

The headless comparison samples the original geometry selector before
the creature data changes. The four sites have the same body counts.
Headless duration changes range from about −2% to +6%. The most expensive
scene remained the largest, with no additional collision bodies. Run 13
independently staged the same sites after the roster edits. Keep the two
display modes separate. A single sample cannot establish a performance
trend. The five zero vectors, four silent dialogue records and two missing
door components allow three upstream controls to bind. No source axes
were rewritten. Run 13 also checked a real cooldown and excessive
remaining duration rejection. Run 15 observed 0/1/2 local idle contact
queries around the health, magicka and spell fixtures, with no idle
redelivery. A real Wizard's Fire release and impact settled. No new full
scene search runs per frame. Only profiles with the new transformation
time their form. Checking a non-player sensing pair adds bounded state
lookups. Many concurrent transformed or paralyzed actors remain unmeasured.

### Inventory and contact courses

The initial stock audit in run 3 flagged exactly the expected additions
to 75 domains, 97 resources and 40,991 records. Four physical phases,
two contact definitions, one coating policy and one spell purpose gave
40,999. The second inventory mismatch in run 6 was the one new movement
profile. After reconciling these changes run 11 passed at 75 / 97 / 41,000.
The later visual follow-up added a winged corpse image reference to
the same catalog. Run 22 observed exactly that change, 4,082 to 4,083
in the AV enemy catalog. After updating that reviewed count, run 25
passed all 11 stock assertions at **75 / 97 / 41,001**. Launch draw markers
for runs 3, 6 and 11 were about 2811 / 2747 / 2755 ms with process exits
at approximately 25.47 / 25.38 / 25.38 s. Of those three, only run 11 passed.

For runs 22 and 25 the wall draw marker increased from 2738 to 3145 ms.
The engine's first-draw measure changed from 2663 to 2719 ms and worst
frame gap from 56.4 to 57.1 ms. Session and provider script counts held
at 542 / 265. Preparation rose from 9.53 to 9.82 s and process exit
from 25.39 to 26.36 s. Both runs included the same new image record.
The separate wall marker includes process startup and polling. These
single observations leave startup variability unquantified. The new
image is requested on the matching death through the existing image
provider. No per-frame asset decoding or publication pass was added.

* Runs 4, 5, 9, 17 and 18 use an installed fixture with a real rat
  attack to isolate each physical phase. These exercise the providers,
  separate from checking source archetype bindings in runs 10, 20 and
  21. The initial low-level touch was resisted. Raising the fixture
  caster level to 20 produced paralysis in the independent rendered and
  headless checks. One free cast survived the lost acknowledgement,
  with no debit or duplicate damage. Run 17 checked the timed native
  state. Run 18 measured a partial drain of 128 internal units per
  positive point and then a later collapse, independent pause,
  attribution, exact continuation and contact release.
* The wings fixture selects the actual Seducer in PH, with tactical
  casting odds disabled to observe the melee transition. Run 7 tried
  to capture mid-attack and correctly failed. The course now checks the
  winged attack and waits for ordinary recovery. Runs 8 and 12 observed
  TEXTURE.284 sequences 23, 22, 20 and 21, rejected a clock beyond the
  policy limit, and restored a completed transformation in a new process.
  Run 12 also checked a real vertical MOVE probe before the change,
  after it and after load. The actual encounter used the hurt trigger.
  The delayed unhurt boundary used a controlled clock on the same rule.
  Runs 23 and 24 extend that exercise to the final casting frame via
  controlled release timing and an actual death through CHAR. Both
  retired the live movement clock and loaded the winged corpse image.
  Run 24 saved two stock-menu slots, then separate fresh processes
  loaded the winged combatant and the corpse. The latter retained
  typed art without a living actor's timer. The selected sprite IDs
  and original sequence metadata establish the mapping. A live DFU
  side-by-side and observation of AI selecting that cast remain open.
  These two runs supersede the earlier winged art observations. They
  do not require replaying the unrelated Castle Masterwing puzzle or
  the controlled rat's strikes. Older saved generations were used only
  by the matching readers in the table.
* Runs 14–16 enter the modded site, load, exercise the traps, riddle,
  doors and teleporter, save again and load in a fresh process. The
  wrong answer did not set flag 42. The correct answer opened the six
  doors. The restored switch stayed silent and the doors stayed open.
  The learned route, charges and current pools survived without replay.
  The reviewed `riddle-OnE.png` shows the question and typed mixed-case
  answer with the ordinary HUD hidden. No new UI layout was introduced.
* Run 19 exposed a real mod binding defect. The raw RDB snapshot predates
  target mapping, so whole-dictionary equality rejected the resolved
  record with derived link metadata. Run 20 compares the five original
  fields and tests the target address separately. A mod changes only
  the interpretation of model 54000's raw axis 10 in site 04467.
  The loose file wins over the installed direction. A separate
  Orsinium dialogue record takes explicit text. Run 21 independently
  decodes the source block and geometry, accepts the exact motion
  binding and rejects changed direction or geometry. Runs 1 and 13
  used stock zero vectors. None of those or the Castle Masterwing
  save chain took this override path. Their observations remain
  applicable. The real mod correction is qualified through binding,
  without claiming a completed traversal past that modified panel.


### Compact run ledger

All paths below are relative to `main_project/tests`. H is headless
and R rendered. Use the indicated mode, selector and suffix. The
antecedent column records the copied generation for a new reader.

* `tools/verify_ph_crossing.ps1 -Mode <mode> -Focus <selector>`
  writes `.checks/ph-crossing-<mode>-<suffix>`. Readers use `-ReadRun`.
* `tools/verify_magic_conditions.ps1 -Mode <mode> -Stage <selector>`
  writes `.runs/magic-conditions-<mode>-<suffix>`. Wings uses a separate
  writer and living reader. Run 24 adds a third process for remains.
* `tools/profile_launch.ps1 -Mode headless -Stage stock` writes
  `.runs/launch-audit-headless-<suffix>`.
* `.checks/rdb-followup-1433` holds the check-only log, explicit input
  list and cleanup helper. The 25 owned course roots retain evidence
  and compact inputs. After writer and reader exit checks, containment
  and reparse checks, recoverable fixtures were archived and verified
  by member hashes. Disposable launch and shader caches were removed.
  Runs 11 and 25 used the launcher's direct compaction. No older run tree or
  global disk usage was inventoried.

| Run | Mode | Selector | Antecedent | Root suffix | Passed assertions |
| --- | --- | --- | --- | --- | --- |
| 1 | H | rdb-geometry | — | `a0c61df1d0214a22adc8df79a0c1a34a` | 68 |
| 2 | H | rdb-mod | — | `563f37f7f5914a99880b84d19023c3fe` | 81 |
| 3 | H | stock | — | `dff2f22674e54224a237db9fa43d38f4` | failed |
| 4 | H | contact-drain | — | `832ccabbef1b48bfa0bcb3b722380077` | 24 |
| 5 | H | contact-touch | — | `479253aa46e94be4b7ed551f765f8422` | 16 |
| 6 | H | stock | — | `cdc185e685c24bda930fdfbf40a94c86` | failed |
| 7 | H | wings | — | `8e480e5033b84e5a9e5a29b8df46bf82` | failed |
| 8 | H | wings | — | `a964c804c4034c0a91766ca606e5c689` | 25 + 13 |
| 9 | R | contact-touch | — | `1193391cf9464b7584a77d452466895e` | 16 |
| 10 | H | rdb-mod | — | `3280422731ec4dc3aa9e89f7313a5b88` | 103 |
| 11 | H | stock | — | `66aeadd863314f86ad1e78406df4e79a` | 11 |
| 12 | R | wings | — | `18aa253e9a844370800f2c0bde0c4007` | 28 + 15 |
| 13 | R | rdb-geometry | — | `213c33d82d454fdd830d21ff8c67df61` | 70 |
| 14 | H | rdb-mod-play | — | `bbe4ae0232304f82acab01ad386ce8d0` | 116 |
| 15 | R | rdb-actions | 14 | `b3dfa9c675f54abd893623e1c4ccfe06` | 110 |
| 16 | H | rdb-continue | 15 | `78619fdcbd964f2dad94e7cf1b41f219` | 42 |
| 17 | H | contact-touch | — | `66103455c33f4b6f8360189d77b7e84f` | 18 |
| 18 | R | contact-drain | — | `d6f52a8c42794f4c8cd635d4a3d3da61` | 28 |
| 19 | H | rdb-mod | — | `de603481ea1f4c88aa2110e3cb1bf55a` | failed |
| 20 | H | rdb-mod | — | `bc4cfba5b4384b8abbca19c01458a2a6` | 112 |
| 21 | R | rdb-mod | — | `ab58a2365e91487a917f57f4882071d9` | 116 |
| 22 | H | stock | — | `7d4327d1eb0c4c809810f0b30b0bca1b` | failed |
| 23 | H | wings | — | `7b0c0a0356c241e3819fc6e55c5c5daa` | 33 + 14 |
| 24 | R | wings | — | `112c84a6cfbe4a72b205818608a31bba` | 39 + 15 + 14 |
| 25 | H | stock | — | `24fecef86eca4b53b0dbdec0180b3a48` | 11 |

The 11 edited JSON files and 19 JSON examples parsed. All changed
local links resolved, including three anchors. Godot check-only passed
for the visual catalog generator. Generation itself was unnecessary
because the original archive records already have frame references.
The whitespace checks include this new file.

## Remaining limits

* No atlas-wide reachability or progression conclusion follows from the
  four sites. Unknown codes stay non-executing. Exceptional axes retain
  the pending owner classification. Silent dialogue, absent lock
  components and the stock action 26 empty poison handler have no
  invented gameplay. The tested TRP-13 special case used a controlled
  record. The axis-10 override used a real block.
* [IMP-028](../tasks/IMP-028.md) campaign parsing, full quest task
  execution, follow-ups, book conditions and LAW trespass consequences
  require their real owners. A classic flag read alone cannot provide
  them. [IMP-048](../tasks/IMP-048.md) remains outside this increment.
  The mixed vampirism/Plague roll and player lycanthropy require the
  infection, transformation, cure and legal/rest integrations. No
  independent Plague roll was substituted. No general cross-location
  Recall or Castle Daggerfall post-Recall bypass was introduced.
* The shared item pools, AI tactics, NPC special powers, combat, hero
  progression, mid-transition and mixed active save cases have no
  exhaustive parity claim. This work does not certify all
  water/flight interactions, every edition's assets, all
  authored overrides, or live frame-for-frame DFU presentation.
* Comprehensive dungeon and atlas progress qualification, wider
  regression and integration, stress, performance and platform sweeps,
  Windows debug/release exports and qualification are **deferred,
  awaiting explicit user instruction and authorization**. Parent work,
  joint provider gates, player review and M3 stay open.
