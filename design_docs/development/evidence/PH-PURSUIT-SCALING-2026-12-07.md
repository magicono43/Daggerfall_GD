# Pursuit scaling repair — 2026-12-07

**Status: partial performance repair. Four-enemy pursuit remains too slow.**

Started **00:12:05 EST (UTC−05:00)** at clean user-committed HEAD
`6b69274169800b7a5ef9cdd62cc74edfeeb1b6eb`. The user reports 60 FPS when two rats
stand close and attack, 35–42 while fleeing, 24–30 with three pursuing rats and
about 7 with a skeleton added. They clarified that enemy count may explain the
drop without a skeleton-specific fault. Applied `diagnose-regression` and
`implement-increment`; focused behavior-preserving repairs and checks only.

Godot 4.7.2 official ed1daf0bf, Windows D3D12 Forward+, Intel UHD 630. Original
game/reference data stays read-only. No source branch changes, commits, exports
or comprehensive qualification. Roots below are in `main_project/tests/.runs/`.

## Reproduction and cause

The existing source-room fixed course records blocked updates with 7–9 motion
probes, including multiple long detours, versus two checks on ordinary successful
movement. The original four-rat fixed course has 5,736 physical probes /10,042
kernel fragments over 720 ticks, including 144 long probes. Mean movement is
7.859 ms; whole measured callback interval is 17.268 ms.

`ph_pursuit_crowd_cases.gd` constructs four independent rats in the real rat-room
geometry. A disposable managed package clones the source block into an authored
block and adds two explicitly declared source markers; no live actor is
teleported or changed. Exact classic payload identity is checked before conversion.
Nonexecuting source action metadata is retained under authored `unused` metadata;
supported action fields/targets and geometry stay explicit. Equivalent authored
secret-door contact guards are rebuilt against the authored record interpretation.
The normal DATA/LOC/WORLD/NPC construction and pursuit paths remain in use.
The other 30 residents remain present. This is a controlled density reproduction,
not the user's exact route or the original vanilla marker arrangement.

The passing natural baseline is
`ph-population-rendered-e6d6eb502604423abda38d6122397f30` (**74 assertions**).
It reproduces severe loss with four rats and no skeleton. The preceding
`ph-population-rendered-a936323ee8d14405bdceab8f4d855f06` records 7.866 drawn FPS,
16.116 ms physics /7.480 ms movement, with all four scheduled on every sampled
tick; its classic-versus-authored inventory assertion was wrong and is retained
as a failed launch, not counted green. Use the passing baseline's recorded timing
for final comparison.

The stationary-attacking observation agrees with the source's early attack-hold
return before traversal. This supports pursuit work as the cause; it is not a
measurement of every stationary combat case. Stock body dimensions are rat
0.85 m high /0.30 m radius, skeleton 1.90 m /0.32 m. Four-rat reproduction shows
that a larger skeleton capsule is not necessary for the failure.

## Repair and ownership

- Sensing supplies a detached `movement_intent` projection with the same current
  validation/prediction and only the observation/remaining fields MOVE consumes.
  Full public sensory projections and owner memory remain unchanged.
- NPC construction can return current dimensions without repeatedly copying body
  provenance. Public full-body reads remain detached and unchanged. MOVE borrows
  its own resolved profile internally; public profile reads stay detached and
  content-ticket changes still rebuild the cache.
- An optional `movement_plan_context` provider method supplies pure,
  route-independent restriction/media facts for one synchronous fragment. The
  ordinary dry-dungeon provider supplies its same existing actual facts. No
  result survives a provider handoff, committed fragment or frame. Other
  providers can omit this method or explicitly opt out; non-ground/water/hazard
  cases keep the ordinary path.
- MOVE's `try_advance_actor` validates current scope, pose, sequence, full existing
  capsule route, loaded bounds and media bounds, then commits immediately without
  a callback. A rejected attempt changes no pose/heading/sequence, so existing
  clearance/detour/door logic can proceed. The legacy rechecking method remains.
  Both use the same commitment and existing single-current-result retry lifetime.
- Current actor reads can borrow one detached, recursively read-only layout
  identity, with the same fresh authorization checks. Its immutable source binding
  avoids repeated deep comparisons. Removal, geometry replacement and retirement
  release the view. CORE indexes current declared slot grants; ready sessions skip
  a fresh-entry predicate that already requires not-ready. These are current facts,
  not histories. Full public actor/profile projections remain detached.
- The support cache owns its freshly constructed private result and still returns
  detached values, avoiding one redundant copy. A query-parameter-pooling prototype
  was removed; it did not establish a useful improvement. No new physics-result
  cache crosses callbacks, movement or frames. Player query construction is unchanged.

No speed, AI cadence, turning policy, collision stride, support rule, pursuit,
combat RNG, body size or native state/schema is changed. There is no action
history, persistent authorization token or new saved processing record.

## Focused evidence and remaining work

Original fixed four-rat witness:
`ph-population-rendered-f569782395584838b412761d3d9170ee`, **79 assertions**.
Intermediate repairs
`ph-population-rendered-43423d412ce64aaabe9a8b5f6a581ced` and
`ph-population-rendered-21c3caaf28374315b8ac8a972089674f` each pass 79 assertions
and exact complete movement/sensing/combat/RNG traces plus settled activity/RNG
against that witness. The first reduces movement to 5.966 ms /whole callback
14.919 ms. Its natural course
`ph-population-rendered-e5bf45add7e54e8f8babea0b96accde0` passes 74 assertions at
11.744 drawn FPS: an improvement, still insufficient. Final results follow below.

### Final measurements

The timing observer was corrected to avoid full sensory projections each tick.
It now reads captured actual MOVE bodies/current pursuit facts, verifies bindings
and agreement with the owner projection, and costs about 0.07 ms per update.
Original and repaired production code were measured with that same observer.
Eight task-owned runtime files were temporarily restored from HEAD for the
original-code runs, then restored byte-for-byte from preserved working snapshots.
No branch, commit or user change was discarded. See `runtime-snapshot.json`.

| Corrected natural course | Drawn FPS | Whole physics interval | NPC movement | Root |
| --- | ---: | ---: | ---: | --- |
| Original two rats | 46.579 | 12.511 ms | 4.172 ms | `ph-population-rendered-6b3750bfc383450e90278e303e56bc12` |
| Repaired two rats | 59.932 | 11.252 ms | 2.726 ms | `ph-population-rendered-c39e3eac830f42769d404ebb5647d942` |
| Original four rats | 7.469 | 16.712 ms | 7.681 ms | `ph-population-rendered-073697efc61f448884c010606190b438` |
| Repaired four rats | 24.748 | 14.602 ms | 5.401 ms | `ph-population-rendered-dd28d9c8ee8d43f2a9a80fd6660a7f74` |
| Four-rat repeat | 19.234 | 15.045 ms | 5.624 ms | `ph-population-rendered-b673916632d4475c8c465559d0d7120a` |

These are bounded development-runtime results, not stable 60-FPS crowd performance.
Four-rat p95 draw intervals remain 56.6–82.9 ms. The original four-rat course has
123 of 157 sampled draws with eight physics updates; repaired courses still need
multiple updates per draw. Roughly 15 ms of scene physics at 60 Hz consumes about
900 ms of CPU time per second before process/render work. Small cost changes near
that limit produce large FPS differences. The physics figures are scene totals per
simulation update, not per-rat costs. Sensing remains about 4.2–4.3 ms with four.
The remaining bottleneck warrants further movement/perception work. DFU-cadenced
perception and a leaner NPC motor remain separate, unimplemented behavioral options;
this repair changes neither AI cadence nor movement rules.

`ph-population-rendered-61ae32f351464b2380f3577c48af9c2a` passes **79 assertions**
on the final code, with exact complete 720-tick gameplay/RNG and settled activity
against the original four-rat witness. Successful direct routes require one full
physical probe; total probes fall from 5,736 to 3,379 in the checked course.
`ph-population-rendered-ef40781546074064a7be4a2bdd7ef494` passes **76 assertions**
and exact two-rat gameplay/activity against the earlier instant-turn opt-out
witness `ph-population-rendered-f59c4e4400b74912921ac0eb13ded750`. Native Sprite3D
property comparisons remain exact within each frame.

New units: direct motion **16**, narrow projections **25**, optional fragment
context **20**. Current adjacent checks: query/support lifetime **24**, CORE frame
and grant boundaries **24** (594 timing comparisons), feedback/contact **57**,
relevance **74**, attack/activity **16**: **256 assertions total**. The new provider
tests cover malformed/absent child flags, strict opt-out, scope retirement,
detachment, rejection and legacy fallback, including hazard-avoid and aquatic
policies whose route-specific qualification must remain on the ordinary path.

Real skeletal death/corpse/depletion/save passes **316 rendered assertions** in
`ph-population-rendered-bc71811e0bef4f1daf808f03e20040e1`. Cold native readers pass
**230 each**: `ph-population-headless-e166d55ee8714c5082a9021c77819039` reads the
pre-turn supported writer `ph-population-rendered-b9235a7d12284c3daf9f885c257140da`;
`ph-population-headless-796196626eeb40ab8c46e629f3913b9c` reads the new writer.

The last two small production edits strengthen malformed optional-provider flags
and defer non-ground/nonempty-media qualification to the actual ordinary route.
All real measured/native cases use ground mode, contact policy and empty media.
Their successful path is unchanged. `audit.py` reverses those exact edits and
matches the prior recorded production hashes; it records this limited evidence
reuse explicitly. The final full witness and final 20 provider-boundary assertions
run after these edits. Do not describe earlier timings/native commands as having
identical final source bytes. No supported save schema/state field changed.

### Failure ledger, cleanup and limits

Prototype fixture/compiler failures remain in their original roots, including
authored-block record conversion, namespace, content-lock/source-guard and
classic-versus-authored inventory mistakes. They are not counted passing. The
intermediate function profile (`ph-population-rendered-00f6682307aa4a608558de814c45e43c`)
captures 152 profiler frames and is diagnostic only. One adjacent RefCounted test
helper was incorrectly launched as a standalone script and did no checks. Its
owned process was identified by exact executable/start time matching its log and
terminated; `feedback-helper-interruption.json` preserves that incomplete attempt.
The correct standalone feedback entry then passed 57 assertions.

`ph-pursuit-dev/final-verification.json` verifies 482 runtime inputs, the explicit
scoped reuse above, complete game/activity comparisons, 256 unit assertions and
58 unchanged classic source hashes. All 37 exact owned roots were closed before
cleanup. Containment/no-reparse checks and verified archives guarded removal of
588 disposable files /40,104,263 logical bytes. Independently verified 375 recovery
members and 761 retained evidence hashes. Reports, original failures, unique
native/mod inputs and necessary captures remain. No copied project/export,
ordinary player storage or external source was changed. Transparent JSON evidence
compression preserves exact bytes/paths/hashes; its separate receipt records
allocated savings. Reused older witnesses/writers were excluded from cleanup.

Changed implementation: NPC sensing/movement/construction; MOVE actor placement
and one private support-cache copy; COMBAT actor/model reads; CORE grants and dry
encounter facts; DEV routing. Maintained coverage adds crowd/direct/projection/
provider cases and updates the frame/kiting course, pipeline tests and focused
launcher. The affected NPC contracts, session interface, IMP-020 evidence and
cleanup ledger accompany the code. Shipped gameplay definitions are unchanged.

Comprehensive feature/project verification, broad integration/
stress/platform matrices and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. No PH/parent/milestone
acceptance status changes. The earlier unidentified skeletal-warrior message
remains unresolved.

The retained `natural-rat-room.png` captures establish room identity after the
measurement interval and stopped physics; their overlay is not an interval-average
FPS measurement. Use the recorded drawn-frame timings above. Severe dips remain.

Stopped **01:59:31 EST (UTC−05:00), 2026-12-07**; elapsed **1 hour 47 minutes
26 seconds**. The bounded behavior-preserving repair and focused checks are
complete and uncommitted. Crowd performance remains open; this is not completion
of the overall performance issue.
