# PH polish 02 — first Imp and automap performance

User-authorized investigation and repairs for frame loss near the first Imp
after the cave/first rat, including ranged/magic decisions, flying movement and
the explicitly requested dungeon automap. Starting clean HEAD:
`578eee8e6adb461a03f15fb05eb0f676178c89c2`. Changes remain uncommitted.
Session start: **2026-12-11 08:25:40 EST (UTC−05:00)**. Initial estimate:
90–150 minutes. Profiling/repair pass completed: **2026-12-11 09:51:44 EST**.
The specific repairs are targeted-verified; residual encounter frame loss and
the broader gates recorded below remain open.

## Reproduction and diagnosis

The maintained `ph_imp_performance_cases.gd` course enters ordinary Explore PH,
equips the stock **Daedric dagger** through inventory/equipment controls, kills
the actual opening rat, saves a real post-recovery native checkpoint, walks the
cave/stairs and samples the first Imp hallway and close engagement. The dagger
implements the user's instruction to shorten the audible fixture fight; no
damage, health, odds or material values were changed. The exact Imp source is
`placement-00001/record-00115` (`enemy-16`), rat `record-00117` (`enemy-18`).
The nearby source bat remains live and joins the fight.

Godot 4.7.2, D3D12 Forward+, Intel UHD630, 1152×648, VSync on, 60 FPS cap and
60 Hz physics. Complete current adapter/data composition, no enabled mods or
concealment, all42 source residents (41 living after the rat). Input uses actual
controls and ordinary eligible wall time. No AI, audio, map scanning, collision,
renderer pass or graphics setting was disabled. Timing runs ran without another
demanding job. Functional controlled-clock checks below are separate evidence.

The original fresh course reproduced59 FPS in the opening,14.2 FPS in the
hallway and30.4 FPS during close engagement. Mean physics work rose from11.0 ms
to15.1 ms per update. At60 physics updates/second this leaves little CPU time for
rendering/process work and causes bursts of physics catch-up. Summed reported
viewport GPU time rose from about11.7 to14.4 ms; that increase does not account
for the observed69.5 ms median hallway frame interval by itself. These viewport
timestamps are GPU measurements, not the process timer. One impossible initial
asynchronous GPU timestamp is omitted explicitly in the compact measurements.

Built-in function profiling identified these hot paths:

| Work | Original diagnostic capture | Repaired diagnostic capture |
| --- | --- | --- |
| Automap advance, inclusive per physics update | 3.24 ms | 1.15–1.32 ms |
| Exact triangle-distance calls | 702,222 / 2,519 map-hit queries | 23,700 / 1,936; then18,487 / 1,634 |
| NPC spell coordinator, inclusive per physics update | 2.60 ms | 1.28 ms after binding-membership repair |
| All current-resident roster reads | 1,360 / 533 physics updates | 420 / 365 after membership repair |
| Flying detour preparation | 3 calls / 21.7 ms total | 5 calls / 6.7 ms total |

Inclusive timings overlap and must not be added. Captures cover comparable live
encounter windows rather than identical combat histories. The profiler adds
substantial overhead; its FPS is not a playable-performance result. The original
capture ended after natural player defeat, and the last diagnostic capture's
navigation assertion failed while backtracking toward an old waypoint. Both
profiler begin/end markers completed, so their recorded function counts/times
are useful diagnostics; neither failed course is counted as a passing journey.
The passing intermediate capture also contains an explicitly shortened close
window due to defeat. See `profile-comparison.json` and original reports under
`main_project/tests/.runs/ph-imp-performance-dev/`.

Flying actors' normal motion/contact work remains measurable, but repeated
detour planning was not the sustained bottleneck in this route. The observed
natural Imp casts were Shock Touch. Real projectile selection/release and ally
rules are checked independently below; this is not a claim that the natural
course exercised every ranged spell or flying configuration. No historical
commit bisect or general frame-rate guarantee is claimed.

## Repairs and boundaries

- **Map lookup:** `automap_index.gd` builds a shared local AABB tree over each
  prototype face's existing three-metre subdivisions. Hits test a narrow set
  before the original exact2 mm distance rule and lexical segment-ID tie break.
  Subdivision, compatibility, scan/protection rays, occlusion and disclosure
  cadence remain unchanged. The owner-level comparison uses512 leaves per face:
  at most48 exact tests per query, and100 indexed queries take about2.8 ms versus
  76 ms for exhaustive lookup on this machine. This is a lookup measurement,
  not an FPS claim.
- **Tactical geometry:** stock explicitly pure MOVE/LOC/contact providers read
  only caster/target for self and early offensive range/facing checks. Perception
  callbacks invalidate the earlier pose proof. A qualified ranged/bow lane still
  collects all current blockers; actual close preparation/release/flight also
  uses the full physical view. NPC contact poses share one LOC-space read for an
  identical ticket while validating every body. Missing required poses fail
  closed. Custom providers retain individual/full-context dispatch unless they
  explicitly opt into the complete pure-query contract.
- **Binding validation:** spellcasting's every-update assignment cleanup now
  asks NPC `sensory_members` about its few retained identities instead of
  rebuilding the complete resident roster. Stock current membership retains
  requester/content/availability/death/banishment gates. Derived NPC providers
  retain their own roster filtering.
- **Current point queries:** stock LOC geometry rays use the existing narrow
  current collision fence instead of copying the broad layout/readiness packet
  for every ray. Custom readiness dispatch remains. Native NPC current reads
  use one CORE snapshot and construct reconstruction tickets only when the
  initialization/reconstruction branch requires one. Admission semantics remain
  unchanged; there is no cross-call authorization cache.
- **Casting activity:** the shell previously flushed performed player activity
  every update while any actor had a cast or flight. Stock caster payment and
  health/source recipient writes already own their exact actor boundaries.
  The shell now queries the casting owner and preserves batching between those
  writes. Controlled/derived/unqualified receivers keep the conservative barrier.
  Caster/recipient boundary failures still block payment/intake, including retries.
  Additional latest-frame player-motion/map timers separate the remaining costs;
  none of these observations is serialized.

| Record | Owner, purpose and required consumer | Release / SAVE boundary |
| --- | --- | --- |
| Subdivision AABB trees | LOC immutable index; exact ray-hit lookup | Index/incarnation retirement; rebuilt on load, never SAVE |
| Full/narrow contact pose view | MAGIC/COMBAT geometry adapter; current tactical/contact query | End of synchronous invocation; no reuse across callbacks or SAVE |
| Requested current membership | NPC; assignment cleanup | End of query; no retained directory or SAVE data |
| Current CORE snapshot | CORE projection consumed by NPC current read | End of synchronous read; no durable grant |
| DEV timing/call observations | Disposable verification fixture/latest counters | Course/query end; never gameplay history or native state |

Current native formats, map knowledge/notes/identities, paid flights, current
NPC cadence, possession custody and unfinished-work SAVE gates remain intact.
The actual post-rat checkpoint from the original code is reused as reader input;
the derived map index is rebuilt by ordinary load, not serialized or migrated.
Contracts: [automap](../../../main_project/scripts/loc/AUTOMAP.md),
[enemy casting](../ENEMY_SPELLCASTING_CONTRACT.md).

## Focused verification and evidence reuse

| Check | Result / scope |
| --- | --- |
| `automap_hit_query_cases.gd`, independent headless/rendered | PASS86 each: exhaustive equivalence over seams, edges, plane tolerance, valid/absent/invalid face hints and placed instances; bounded exact work |
| `automap_owner_cases.gd`, headless | PASS157: existing map owner/knowledge boundaries |
| `automap_disclosure_cases.gd`, independent headless/rendered | PASS19 each: real Jolt occlusion, closed/open door, upper storey, actual viewpoint/exclusions, pause/visit/motion invalidation and retirement |
| `magic_contact_query_cases.gd`, independent headless/rendered | PASS24 each:42-NPC full-view equivalence, current blockers, callback pose mutation, missing-pose rejection and custom dispatch |
| `npc_query_scope_cases.gd`, independent headless/rendered | PASS23 each: ready/reconstruction admission, expired scope and actual ray equivalence/custom readiness rejection |
| `npc_tactical_directory_cases.gd`, independent headless/rendered | PASS10 each: requested membership, removal, availability, content/scope/requester freshness and derived roster dispatch |
| `casting_activity_boundary_cases.gd`, independent headless/rendered | PASS22 each: no per-tick stock flush, conservative custom dispatch, rejected caster/recipient write barriers and exact retry |
| Existing enemy casting `basic`, headless | PASS40 before membership repair; its unaffected touch/payment/melee observations are retained, not described as a latest-build run |
| Existing enemy casting `boundaries`, headless/rendered | PASS45 each, repeated for the casting-activity delta: obsolete heal, fresh sight, ally knowledge versus real blockers, strict yaw, lost-facing cancellation, real projectile payment/delivery and source removal |
| Original fresh ordinary encounter | PASS27; root `ph-hud-rendered-5513b6445f1e4d4e81ffb8ac630b9d7c` |
| Intermediate repaired fresh encounter | PASS27; root `ph-hud-rendered-2e2a87485b0449c8930bbc6a7033e050`; superseded for final frame results below |
| Separate-process original-checkpoint native reader, headless | PASS10; `ph-hud-headless-ba98941a057c4cd19227b5c2393f2c25`; actual load rebuilt43,675 segments from365 placed sources in2.45 s;690 original earned segments retained by count |
| Combined repaired fresh encounter, rendered | PASS27; `ph-hud-rendered-c2250dc47b864c32b49f587ba149faa9`; final measurements below |
| Ordinary paid Invisibility cast/removal, rendered | PASS11; `ph-hud-rendered-b9b2b393f05a4665906d47073bcd437a`; confirms the stock player casting path after activity repair |

The unit/occlusion checks precede the membership-only change. Their map/contact/
ray behavior and inputs remain applicable; later contact formatting/comments do
not invalidate their observations. The native reader follows the map/contact/
directory repairs. Its unchanged index, scope and saved input observations remain
applicable after the casting-activity delta; that checkpoint contains no active
cast/flight. Final fresh rendering, paid player casting and repeated headless/
rendered enemy boundaries exercise the new activity path. Source identities,
engine hashes, settings and original failures remain in exact run roots.

Fixture failures are preserved and separated from product failures. Early course
setup used an unsuitable rat approach/weapon, a floor planner without the stair
sampler, or attempted SAVE before swing recovery. These were corrected through
ordinary setup, maintained capsule navigation and waiting for the actual recovery;
the SAVE rejection was preserved. Natural defeat is recorded as a shorter sample
and prevents a claimed retreat observation. The navigation helper now resumes
from the nearest remaining hallway waypoint after live pursuit/knockback, rather
than backtracking through pursuing bodies. It still requires walking the approach.

The existing `boundaries` test initially failed publication because its older
custom tactical order omitted the now-required bow category. It then exposed an
obsolete assumption that an expanded Shaman loadout always chooses healing as
its first self spell. The maintained boundary fixture now retains the bow route
and explicitly assigns the two spells its assertions require, heal/projectile.
It checks that initial heal precondition before dependent assertions. All release,
payment, ally and interruption assertions remain; production loadouts are unchanged.

## Final frame results and review

Final ordinary fresh run, with all repairs, compared with the preserved original
fresh course:

| Sample | Original FPS → final FPS | Median frame ms | p95 frame ms | Mean physics ms |
| --- | --- | --- | --- | --- |
| Opening, Daedric dagger drawn | 59.60 → 59.47 | 15.61 → 15.75 | 20.93 → 21.53 | 11.03 → 10.80 |
| First-Imp hallway, moving | 14.22 → 24.44 | 69.49 → 35.50 | 113.28 → 86.89 | 15.11 → 14.18 |
| Close engagement | 30.44 → 33.26 | 31.62 → 30.82 | 52.39 → 40.00 | 14.07 → 13.57 |

Hallway samples contain362/361 physics updates over about6 seconds. Close samples
contain722 updates over11.96 seconds originally and628 over10.40 seconds finally;
the final player was naturally defeated, so no retreat or complete12-second
survival is claimed. Original/final close poses differ by about4 cm. Live combat
and ordinary input timing do not replay identical RNG/contact histories.

Intermediate fresh runs after map/contact repair measured28.56/33.81 FPS in
hall/close (9.67-second close window). After the directory repair, before the
activity repair, another run measured19.92/25.28 (only1.62 seconds close before
defeat). These passing course reports are retained; they are not discarded as
outliers or advertised as sustained frame-rate guarantees. Combat variability,
GPU/CPU pressure and short defeated windows limit exact FPS comparisons. The
owner-level work reduction and exact geometry/boundary tests establish the
specific repairs more directly than one live FPS number.

Latest ordinary timers separate the remaining work: about0.92 ms/update for map
discovery,4.51 ms for player MOVE,2.69 ms sensing,1.15 ms spell coordination,
1.50 ms NPC motion,1.01 ms enemy physical combat and0.03 ms magic advancement in
the close sample. Summed viewport GPU time was15.63 ms. Index preparation was
2.55 seconds once at fresh entry for43,675 segments/365 sources. This assesses
the complete PH data volume; the small lookup fixture alone is not the scaling
claim. These costs still leave substantial frame loss near the encounter. The
repair reduces measured redundant work and improves the hallway/tail; it does
**not** establish that PH combat performance is fully solved or a steady60 FPS.

Compact unprofiled data and calculation code:
`ph-imp-performance-dev/{before-fresh,after-fresh,final-fresh,delivered-fresh}-measurements.json`
and `summarize.ps1`. `delivered-fresh` is the final combined implementation;
`final-fresh` names the earlier pre-activity-repair run and is retained with its
original identity. `profile-comparison.json` contains normalized diagnostic
function counts/times. Every course's source identity captures the engine,
runtime/native/content inputs and actual configuration; no later run is relabeled
as execution of an older implementation.

No comprehensive checkpoint, broad AI/map stress matrix,
Windows export or platform qualification was executed or authorized here.
Those broader gates remain deferred awaiting explicit user instruction and
authorization. Human feel review and existing parent/joint/milestone obligations
retain their status.

Repeatable player check: enter Explore PH, equip a Daedric weapon, kill the first
rat, walk up the initial stairs through the first Imp hallway, then face/engage
the Imp and retreat toward the cave. Compare the same camera/settings with the
previous run. The stock map must continue revealing only earned nearby geometry.
The maintained launcher is `tools/review_ph_hud.ps1 -Mode rendered -Stage imp-combat`;
`imp-smoke` checks entry and `-SourceRun <exact checkpoint run>` reuses native
post-rat setup. Headless results establish no rendered FPS claim.

## Retention

All owned engine/launcher jobs returned; ordinary non-elevated activity inspection
found no running Godot process before compaction. The exact24 roots in
`ph-imp-performance-dev/owned-roots.json` were reviewed for direct containment and
reparse paths. Removed55 understood runtime directories, including127 reproducible
shader-cache files, after independently verifying210 archived unique-input
members by length/SHA-256. Native PowerShell literal paths guarded removal.
Reports, source/fixture identities, original failures, function profiles, captures,
measurement code and recoverable settings/mod/native inputs remain. The original
small native `5513…/user` checkpoint remains directly usable by `-SourceRun`.
`cleanup-plan.json`, `cleanup-result.json` and each `runtime-inputs-index.json`
record the exact targets and archive checks. No full build, copied project or
export was created or retained. Other task roots, actual player storage, shared
project caches, installed tools and classic/reference/base data were untouched;
global storage was not inventoried or measured.
