# Dungeon mechanisms continuation · December 12, 2026

[IMP-042](../tasks/IMP-042.md) · [assignment](../handoffs/DUNGEON-MECHANISMS-CONTINUATION-PROMPT.md) · [prior review](DUNGEON-MECHANISMS-REVIEW-2026-12-12.md)

Working tree over `b301605eddc003d56739e202c98641d97c45bce1`. Windows,
Godot 4.7.2 stable `ed1daf0bf`, 60 Hz. No source archive edits. Started
20:48:44 EST. All six bounded engineering points are implemented and
focused checks passed. Next action is player review of the ride and sound.
No further engineering point from the six is pending.

| Point | Implementation and focused evidence | Integration result |
| --- | --- | --- |
| 1 | Reproduced a missing real overlap and misleading lever text. Bounded exclusion retries distinguish unknown contact. Selected label follows active path. Stop and release counted. Opt-in query and stage totals. | Verified in PH, one stop and one resume |
| 2 | Shared pure plan, source guards and fingerprints. LOC applies attested slices and advances dispatch. Two controls, busy rejection, successor order, completion, exact retry and release pass. | Stock and mod readers passed |
| 3 | Reproduced −8.33 mm in both orders. Relative peer sweeps and monotone holds retain 25 mm, allow 11.67 mm remainder at 45 mm, stop at 8 mm stationary. Rechecked following group after clamp, unrelated travel, NPC and rider. | Blocked restore and release passed |
| 4 | Reproduced revisions 2 through 6, now five 2s with MOVE cursor 5. Active closures and panels, selected source proposals and compact continuity. Real fan/survey with controlled room refines through wait and lock edit, discards after movement. Shape and incarnation changes invalidate. | Pending closure, mapped lift and bookshelf passed |
| 5 | Full-path filtering, local query reuse and empty swept envelope. Actual guarded throne passes seat, arm and gap probes. Rider reproducer also caught and fixed a push through a second surface. | 61/61 empty sweeps skipped prisms. Explore and survey rides passed |
| 6 | Scoped capabilities and keyed edits. Registry tests pass for independent and conflicting edits, provenance, legacy replacement and invalid input. | Installed, loose, Open, Lock, doors and six cold restores passed |

Small owner cases and logs use only `main_project/tests/.runs/mechanism-continuation-01a26d15`.
The earlier review roots remain untouched. Controlled scope, player and NPC inputs
exercise production LOC, MOVE and native physics, without qualifying real entry.
The idle fixture initially lacked a declared axis and used its old stub as a 3D
parent. Corrected setup and reran all 36 checks.

Full IMP-042, IMP-033/058, joint PH, milestone and player acceptance remain
open. Comprehensive verification, broad sweeps and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.

## Real PH observations

Stock headless source, 5 placements, 622 bindings, 63 mechanisms and 42 NPCs.
The table uses the passing writer with no additional navigation frames.
Microseconds per full coordinator call. Nearest-rank p95. These are short
windows, especially release, and include unrelated movement work.

| Window | Calls | Mean | p95 | Max | Proposal mean / max | Empty throne sweep |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Remote entry | 11 | 1574 | 1732 | 1732 | none | — |
| Stationary on deck | 20 | 1660 | 1722 | 1731 | none | — |
| Travel | 35 | 2849 | 2916 | 3069 | 230 / 242 | 35/35 |
| Blocked | 20 | 3045 | 3220 | 3756 | 221 / 228 | 20/20 |
| Release | 6 | 2845 | 3153 | 3153 | 231 / 292 | 6/6 |

The review measured 1708 µs idle, 3241 µs riding and 495 µs per active
proposal. No general FPS or budget claim. During travel the proposal included
58 µs building members and 134 µs checking the group. Commit averaged 169 µs.
The two rider passes together averaged 407 µs, with 140/210 member pairs
excluded and 280 exact member queries. The rider timer includes its queries
and any obstruction retry. The blocked window had 20 retries in 20 ticks.
These costs nest inside the coordinator and must not be added to its total.

## Controlled measurements and coverage

Run the [maintained cases](../../../main_project/tests/source_mechanism_cases.gd)
via the 4.7.2 console with `--headless --path main_project --max-fps 60 --script res://tests/source_mechanism_cases.gd`.
Append `-- scale push throne` for isolated measurements or `--` and any
listed stage name to isolate a failure. The separate idle script uses the
same flags. Use disposable APPDATA, LOCALAPPDATA and log paths.

| Headless stage | Result |
| --- | --- |
| Default owner cases | 149 checks. Dense overlap, blocked feedback, idle controls, two controls, collision ordering, clamped replay, hydration, map, push and keyed edits |
| Idle fixture | 36 checks including native drift, shape replacement, custom source, recovery and stale scope |
| `scale push throne` | 15 checks. Stock model 41123 and current source guard. No change to 22 push iterations. |

Isolated µs, 100 samples per row after 10 warmups. Preparation and commit
use the real source bridge. Active includes one remote capsule overlap.
The prior review medians are historical, measured before this pass.
The intermediate baseline in `before4-scale.log` includes the first
three repairs and still prepares all members.

| Bodies | Mode | Review median | Before activity change median | Final mean / median / p95 |
| ---: | --- | ---: | ---: | ---: |
| 3 | Remote | 55 | 56 | 55 / 55 / 56 |
| 3 | Nearby stationary | 296 | 306 | 272 / 269 / 275 |
| 3 | One moving trio | 397 | 421 | 378 / 373 / 382 |
| 12 | Remote | 144 | 149 | 146 / 146 / 147 |
| 12 | Nearby stationary | 798 | 834 | 452 / 446 / 461 |
| 12 | One moving trio | 1027 | 1058 | 573 / 553 / 605 |

Full remote pose validation still scales with body count. In the 12-body
active case preparation / overlap / commit averaged 359 / 11 / 203 µs.
Rehashing all support IDs separately cost 51 µs. With 58 idle doors and
12 source models, the controlled LOC tick mean fell from 29.10 to 0.37 µs
over 1000 calls. This isolates owner dispatch, excluding the rest of the motor.

Three moving bodies with a confirmed hover push used 70 then 28 exact member
queries per call. Before / after mean, median and p95 were 1049 / 1032 / 1078
and 267 / 263 / 295 µs. In an empty world the guarded throne check took
15 µs median and 16 µs p95 (200 calls after 20 warmups), compared to the
review's 207 / 261 µs. A small solid placed in actual seat and arm gaps
forces exact fallback without blocking. Surface contacts stop motion.

## Presentation and limits

Reviewed the rendered approach to the raised lip, the original lever, the
overhead stop, the throne beside the gap to the upper hall, and the live map
and opened passage. Stock Forward initiates climbing to board. The ride does
not require more climb input. From the deck, the walk past the chair reached
the hall without flight. The short lever finished before the platform. Its
inspection continued to explain a stop. The status signal reported a single
stop and release. Audio evidence is from the real selector, moving voice
anchor and no-replay checks. Loudness, subjective feel and acceptance remain
with the player.

A stopped source stays put while occupied. No actor eviction or timeout was
added. Live enemy positions and attack timing can change which attempts can
board or save. Some unsuccessful courses logged stale enemy attack recovery
or unavailable NPC clearance. These runs prove neither a successful save nor
a cure for general NPC or combat issues. Separate attack, general NPC lift
travel, unresolved classic behavior and other dungeon content remain outside
this work. Physical proof is limited to the admitted motion families and
bounds. No retry history or automatic old-save migration.

## Changed interfaces and verification scope

- DATA `mechanism_plan.gd`, `mechanisms.gd` and `definition_registry.gd`
  prepare directed paths and support keys and merge bounded, keyed patches.
  Installed and loose test records retain their own leaf provenance. There
  is no new library, imported source, classic correction or asset license.
- LOC [mechanisms](../../../main_project/scripts/loc/MECHANISMS.md),
  `mechanism_persistence.gd` and `dungeon_assembly.gd` own current motion,
  dispatch, geometry freshness and reconstruction. SAVE still uses
  `mechanisms-native-v2` and `movement-native-v6`. Preflight resolves the
  locked inputs separately. No history, extra save fields or migration.
- MOVE [source motion](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md),
  `source_mechanisms.gd`, `source_mechanism_collision.gd`, `mechanism_motion.gd`,
  `source_support_native.gd`, `ground_coordinator.gd` and `placement_authority.gd`
  prepare physical candidates, inspect current occupancy and deliver bounded
  consequences. MOVE `world_interaction.gd`, WORLD `local_session.gd` and
  MAGIC `object_spells.gd` validate the target and its applicable operations.
- Fixtures include the two source scripts, PH lift and mod cases, door and
  shared geometry and movement cases, the door launcher, PH automap entry
  and its ordinary navigation helper. The automated
  courses use ordinary stock controls plus scoped test inputs and explicit
  failure injections. Only a controlled fixture introduces the overhead solid.
  No NPC is moved by the tests to obtain clearance.

## Run identities and evidence reuse

Roots below are literal children of `main_project/tests/.checks/` unless marked
`.runs`. Each PH launcher records code and fixture identities. PH uses the
pinned read-only classic source with the shipped resource manifest, stock
opening clock and fixed fixture inputs. Each process uses isolated storage.
The engine's headless root-certificate message and the negative nonfinite
mod fixture's exponent warning are expected.

| Owned root | Focus and result |
| --- | --- |
| `.runs/mechanism-continuation-01a26d15` | Small scripts and logs listed above. `before-saturation`, `before-blocked_info`, `before3`, `before4-scale`, `before5`, `before-notice` and `clamp-examine` record initial observations. Final `controlled`, `measured` and `idle` replace exploratory failures. |
| `ph-lift-headless-1d8a2ef658504aebb7c4d60c0f5df05f` | Source failed. Extra 20 timing ticks altered occupancy on descent. Rigid contact qualification also incorrectly rejected a standalone sweep probe before its NPC and thin-solid tests. Moved the check to assembly preparation and sampled existing entry frames. |
| `ph-lift-headless-cda6a4c3354b461aa06f1a12a9910cff` | Correct lower endpoint, NPC and thin-solid checks. One remaining failure. A click actually hit the rising slab. Preserve busy feedback while denying direct activation on an idle linked-only surface. |
| `ph-lift-headless-d7cd30d67e9f4e608e8f8c874e01c954` | Source 213, separate reader 331 passed. Five real saves. Timings above. Later changes coalesced simultaneous notifications and adjusted fixture presentation and mod file order. These do not change physical decisions, saved fields, preflight or cold placement. New notification coverage is separate. |
| `ph-lift-rendered-1cb137299e994df8b607c909a02a6890` | Interrupted repeated descent with an enemy attack recovery warning. Render readback allowed 12 additional simulation ticks at mid-travel. Not a passing run. |
| `ph-lift-rendered-d32870a6cce34614a99b06d6534564f7` | Holding simulation for screenshots returned the fixture to a render frame. One fewer MOVE interval than headless. The current pose of enemy-19 blocked descent. Real occupancy remained authoritative. Resume the fixture on a physics frame after readback. |
| `ph-lift-headless-384ae483baae4a469441f0773733b942` | Mod writer failed its package winner assertion. Whole-array file sorted after the keyed edit. Corrected the fixture filename, preserving the normal registry order. |
| `ph-lift-headless-5a6e1662227a41049a448d269dd8df74` | Mods 84, separate completion-wait reader 70 passed. Ordinary package plus captured loose edits, audio anchor, lock, guarded rejection, exact reconstruction and no cue replay. Later screenshot timing is rendered-only. |
| `ph-lift-rendered-771b57ad51d840679e6bef287f9cd24e` | Five failed return assertions. A bat under the plate held the chain beyond the fixed delay. Later clicks were busy and the lower save was invalid for this course. |
| `.runs/magic-objects-headless-85305d9475f04f3686f0aac06e3c4a6b` | Headless MAGIC doors 52 passed. Real Open and Lock with door-only selection and access requirements. |
| `ph-lift-headless-c1d37b5f284045cf96f15e09e19bd39e` | Headless incompatible 20 passed against an isolated copy of the successful headless writer. Changed motion rejected before teardown with the outgoing session, pose and pause intact. |
| `ph-doors-headless-29b149c71e3d4d06a6dbe319cbeb07ad` | Legacy doors writer failed. Old population and mechanism counts, obsolete cave wall and route assumptions and a whole-session combat count covering live enemies. No reader credit. Stock survey lock, bashing and blocked bookshelf operations were reached. |
| `ph-lift-rendered-1011e8007bf34ccd96a4ff50c10af143` | Interrupted by enemy recovery after the extra return wait. The fixture now checks settlement before any further command or save. Different render timing changed which live NPC followed the walk. Align first input with the eligible MOVE interval. |
| `ph-lift-rendered-a89a5c5c5bfe465cade0d35ad09ff38b` | Rendered source writer passed 224, five saves. Fixed first input at MOVE interval 12 across displays. Reader failed after restoring the exact blocked pose. It advanced 17.95 mm during the registration of the external test ceiling, causing 4 failures including the independent capsule probe. |
| `ph-lift-rendered-01a26d15-cold` | Rendered reader 347 passed on a SHA-256 checked copy of all 9 save and expectation files from the preceding writer. Verified the test ceiling in the native query space before releasing the observation gate. All five restores, exact owner and rider facts, clear capsule, blocked wait, release, endpoints and no replay passed. Only reader setup and independent door checks changed. New setup does not invalidate the earlier headless reader, which observed no overlap. |
| `ph-doors-headless-da38f5e5c2644eef98c60027b279a635` | Door writer failed 3 checks after the cave-wall collision left the player on an incline. The fixture now measures the actual 43 actors and 58 ordinary doors plus five special records, uses a static capsule contact witness on the steep face, and isolates RNG consumption at the successful click. The lock, bashing and independent bookshelf checks passed. |
| `.runs/ph-automap-rendered-3f5773938c0847ffaf4cea2ba294be77` | Rendered exploration setup failed. No discovery or map UI after 35 frames. Stopped dependent checks and added setup observations. |
| `ph-doors-headless-ae22dfde50964c188b3899564d0e5956` | Isolated ordinary door entry reached and opened the cave door. Failed entry into the open doorway. Grid spacing of 0.4 m missed the entire 0.24 m radius at this offset. Use a finer local grid and stop on setup failure. |
| `.runs/ph-automap-rendered-095da33b84db4705a984c19bdcd39813` | Rendered smoke caught an application focus hold. Zero MOVE intervals, no discovery and no input. Unattended map entry now delivers the ordinary focus-return callback before sampling. No interactive or runtime focus change. |
| `ph-doors-headless-7a9bbf3585bc4d0e86a2dfcebb53171e` | Headless `verify_ph_doors.ps1 -Focus passage` writer 55 and separate reader 41 passed. Actual Explore input opens, crosses, closes on the player, restores the occupied pending state, and restores open passage without a draw or cue. Recheck the integrated writer because the ordinary entry after the independent cave-wall probe changed and prior readers never reached the bookshelf or lock saves. |
| `.runs/ph-automap-rendered-fa11dec2188c4391b8a8a874b8080416` | Map discovery, opening, cave disclosure, five ordinary stair legs and control approach passed. Boarding interrupted with a stale enemy attack warning. The old route deferred its first learned heal until after the lift save. Check current pools before crossing as well as after restore. |
| `ph-doors-headless-445fd1fc88ea410b9a11b4c9c37d0495` | Integrated headless doors writer 1,012, separate reader 97 passed. Six saves covering occupied closure, open passage, opened bookshelf, physical lock, unlocked door and picked lock. Actual guarded MOD and loose profile, stale request, practice and lost acknowledgement exercised. This includes the real 231 → 230 route and blocked recovery. |
| `.runs/ph-automap-rendered-712c56b9564c43798a1524a1df1aa8d2` | The rendered approach again reached the hall, this time with 4 health. An ordinary cast started but the session ended before its effect. Check vitals on the stair legs, leaving collision, NPC attacks and casting costs unchanged. |
| `ph-lift-headless-3b8b61683cb74349a37fec215fdb74d8` | Headless ordinary lift writer reached the lever and mid-travel with 7 health. A flying NPC (enemy-23) held the slab at 1.633 s, invalidating the free-travel rate probe and subsequent controlled obstruction assumptions. During the interrupted scenario native capture also rejected enemy-13 clearance. No credit for the rate, endpoint or reader. Earlier real healing, ordinary reposition on a held lift and explicit running and combat preconditions now precede the probes. |
| `.runs/ph-automap-rendered-3ffd7474df684513b9c39b2cdf117bd7` | Rendered ordinary boarding, live map marker, disclosed moving slab and model transform passed. SAVE rejected an unfinished enemy attack. Wait for combat readiness while still moving. The new wait helper retains the earlier lower endpoint test and limit. Both affected scripts passed independent Godot parser checks. |
| `ph-lift-headless-d493392f9b254dc2a674c678e333cd75` | Headless second ordinary route lost the session to an enemy attack on the final stair. Its next planner sample encountered a retired space. Guard replanning by session and simulation, and use the same paid spell and short waits as the passing rendered journey. |
| `.runs/ph-automap-rendered-fa042840302243bf85cc8887f34f84ce` | Rendered automap exploration 95 passed. Actual ordinary entry and stairs, closed/open cave, central hall, live lifted marker and slab, map note, moving native save after 11 eligible frames, upper exit, reload, lower walk-off, bookcase stair, activation and passage, retirement. Subsequent extraction of the same paid spell loop to the lift helper preserves decision, caster, timing and assertions. The added replanning guard only affects retired or paused sessions. |
| `ph-lift-headless-9c6917c540c243138a8fbf794d600874` | Headless stair route failed during a prolonged detour on the third leg. An unavailable physics space exposed another fixture assumption inside the walk itself. The shared walker now stops on a retired or paused session or unavailable space. Keep continuous walking for this course, retaining the extra healing opportunity on the long ascent. Active paths still check the same collision and waypoints. |
| `ph-lift-headless-9d90c6a42fd447e592b2254aeeeb60af` | The walker correctly stopped on player death. Health was only 24 before the fourth leg. Use the same fixed first MOVE interval as the lift survey, check every leg and allow additional paid healing before this longer obstruction course. The map route retains its own threshold. |
| `ph-lift-headless-7f066c6d70ca46da91b476123531f271` | Headless ordinary `-Focus lift` writer 163 and separate reader 267 passed. Ordinary Explore from the cave, all five stair legs, boarding and upper exit, lost acknowledgement, paused and half-rate travel, compression, detachment, four real saves and exact cold restore. Started on MOVE interval 12. Health at mid-travel 28. No reposition was needed in this run. |

## Evidence retention and repeatability

The launcher identities include engine and fixture SHA-256 values. The separate
headless source writer predates the status signal consolidation and deletion
of an unused native constant. Both its five-save reader and its timing sample
remain evidence for those physical paths. Current notification assertions and
the rendered ride check the revised signal. Later navigation, screenshot and
combat-boundary changes affect the named routes. The new guard returns only
for a lost session, simulation hold or unavailable space. It cannot explain
a pass on an active path. Real timings use the dedicated headless sample
above. Later overlapping integration runs are correctness observations only.

The small-script root retains `covered-inputs.json` with 27 verified project
files, including both small suites, and `compact-plan.json` and
`compact-result.json`. Engine children exited before cleanup. Containment,
reparse and activity checks covered only the 30 listed roots. Verified the
length and SHA-256 of each of 338 non-cache user files in 29 archives before
removing the disposable profiles and caches. Retained 500 files, 37,482,101
logical bytes, including reports, source identities, failure logs and
captures. No copied projects or exports, no older-root cleanup and no global
storage measurement. For another reader, restore the applicable
`owned-inputs.zip` contents and expected facts into a new isolated run.
The archived inputs at the listed roots remain unchanged.

Review remains in the working tree. No commit, release qualification,
milestone acceptance or change to delivery order.
