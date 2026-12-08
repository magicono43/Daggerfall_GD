# Player movement preparation — 2026-12-07

## Scope and identity

The user authorized targeting repeated player movement preparation while retaining
gameplay/mod support, with focused checks and four/five-rat stair comparisons.
Started **2026-12-07 19:18:55 EST**, clean HEAD
`007ddd8babbcb0fcc795b32dbeec4626c296b063`. Applied implement-increment.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, complete
current adapters and real five-block Privateer's Hold. Reference/classic/base
inputs remain read-only. Changes remain uncommitted.
Focused pass completed **2026-12-07 19:45 EST**, approximately 27 minutes.

## Implementation and lifetime

The player coordinator asks for combined current body/air facts after the existing
gait and facing preparation. Their separate detached projections share one LOC
read. It does not carry an earlier posture authorization through callbacks.
Ground commitment also passes its just-validated current context to private
posture preparation, avoiding another identical LOC/body projection. Mechanism
preparation retains its original public handoff and revalidation ordering.

Posture preparation always checks the current capsule. It can omit the second
volume check only when the proposed centre and native radius/height are exactly
identical. Changed dimensions/centres still require full target clearance; no
epsilon, overlap escape or speed/posture policy is added. A route checks both
full endpoint volumes and its complete sweep while omitting the redundant third
start-volume check. Independent routes continue to validate their start. All
future requests/proposals revalidate current geometry, body and occupancy.

LOC prepares a climb fingerprint only for a usable stock immutable-mesh contact.
Layout, root, body layer, native shape, pristine resource and current binding are
still validated before querying. A positive result receives the same detached
record and source/transform digest as before. Negative results retain no identity
or grant. Alternate mesh providers retain identity-before-query ordering; custom
surface overrides keep their public dispatch. No climb clock, grip rule, RNG,
collision tolerance, stride, step/slope limit or fingerprint value changes.

`prepared_player_queries()` is a pure implementation capability, not a preference.
Default custom/derived player/LOC implementations retain the old method path;
explicit opt-in promises the complete pure combined contract. DATA definitions,
mod overrides and authority boundaries remain. All preparation is call-local:
there is no cross-frame query cache, new retained record, callback-spanning proof,
processing history or SAVE field. Current gameplay state and unfinished work keep
their existing owners and release conditions.

Production changes: `main_project/scripts/move/placement_authority.gd`,
`ground_coordinator.gd` in that directory, and `scripts/loc/dungeon_assembly.gd`.
New maintained checks are `main_project/tests/player_preparation_cases.gd` and
`climb_preparation_cases.gd`. Posture/climbing contracts and IMP-012/024 progress
link this evidence. No parent/joint status changes.

## Focused checks and freshness

Working evidence: `main_project/tests/.runs/ph-player-preparation-dev/`.
`focused-results.json` records 286 assertions across five directly affected
suites in independent headless/rendered commands. The new player fixture uses
real native geometry with controlled CORE/LOC and compares full flat/step motion
results. It checks exact query-count reduction, independent admission, thin-wall
sweeps, failed standing clearance, initial overlap, changed geometry between
proposal and commitment, current-context rejection and detached projections.

The climb fixture uses real immutable mesh/BVH and native body/shape bindings.
Positive/negative samples remain exact; positive fingerprints remain current,
changed transforms alter grip identity, and stale/non-solid/modified/foreign
inputs still reject. Alternate provider ordering and inherited override dispatch
are checked. Existing current-air occupancy, NPC stair settlement and prepared
NPC-boundary cases remain passing. These controlled fixtures do not qualify a
broad mod/traversal/SAVE matrix.

The actual source-dungeon contact/grip course passed 44 rendered assertions at
`ph-climb-contact-rendered-654999cea1e344e8ab72a68a3f56a4e6`, including full-capsule
clearance and grip continuity. Its unchanged maintained launcher was used with
only the development copy's project/output roots redirected to isolated `.runs`.
The original production launcher and classic inputs remain unchanged.

The fresh 720-tick five-rat baseline and final witness match gameplay/RNG and
settled activity state exactly, with 25,200 native sprite-property comparisons.
Baseline: `ph-population-rendered-bdfb2134ed7e4c588d8558c631301964`; final:
`ph-population-rendered-b529a4a9deba4d92bace973cbb7e1ba2`.

The earlier qualified function capture in
`ph-owner-preparation-dev/after-function-profile.json` is reused only as a
before-code diagnostic. Every guarded runtime/input byte and the engine matches
the fresh baseline identity; the original check found no changes before edits.
The three original production sources are separately preserved with exact
baseline hashes. Profile overhead prevents using its FPS as natural-frame evidence.

## Matched large-stair courses

Forty-second Debug courses retain the existing 60 FPS CLI cap/VSync, 60 Hz physics,
stock armour, source stairs and complete current adapters/resident population.
No competing demanding job ran during timing. All qualified courses pass the
unchanged 88 pursuit/climb/clearance/recovery assertions, including at least 300
moving ticks per rat, peak climbing over 3 m and sustained pursuit.

| Scene/phase total | Four before | Four after | Five before | Five after |
| --- | ---: | ---: | ---: | ---: |
| Average FPS | 54.56 | 51.48 | 35.31 | 36.08 |
| Average frame, ms | 18.33 | 19.43 | 28.32 | 27.72 |
| 95th percentile frame, ms | 30.16 | 31.40 | 48.32 | 44.50 |
| Whole measured physics update, ms | 12.78 | 13.08 | 14.25 | 14.11 |
| NPC movement phase, ms | 3.18 | 3.38 | 4.06 | 4.00 |
| Sensing/scheduling phase, ms | 3.03 | 3.14 | 3.34 | 3.38 |
| Enemy combat phase, ms | 1.45 | 1.50 | 1.72 | 1.70 |
| Unclassified CPU remainder, ms | 4.39 | 4.23 | 4.35 | 4.19 |
| World viewport GPU, ms | 10.48 | 10.57 | 11.58 | 12.10 |
| Rendered intervals / physics updates | 2,177 / 2,400 | 2,055 / 2,400 | 1,409 / 2,400 | 1,440 / 2,401 |

These are totals for the scene/update, not individual enemies. The remainder
includes player movement plus other work; it is **not** a dedicated player timer.
GPU work overlaps CPU and cannot simply be added. Different live encounters and
steering/pacing produce different trajectories (e.g. four-rat player travel was
118.8 m before and 191.5 m after). This pass does not demonstrate a consistent
whole-scene FPS improvement: four was lower, five only slightly higher. Both
remain short of consistent 60 FPS. The reduced local preparation work is assessed
separately by exact query counts, equivalence and the function profile.

The first post-change five-rat repeat,
`ph-population-rendered-a52b4c8083754be1a63fcd4b1e5a3cb5`, failed the sustained
movement gate while passing the other checks. Its FPS is excluded; the failure
is retained. The unchanged repeat passed all 88. No assertion/threshold, steering
course or gameplay parameter was weakened. This repeats a known limitation in
the finite crowd course's repeatability rather than establishing universal
stair-crowd behavior from a selected passing run.

Qualified fresh before roots:
`ph-population-rendered-b5c28477b503466e996000a08f40bcfe` (four),
`ph-population-rendered-29d8d4e5e155497da2de163bfa169e3a` (five).
Qualified after roots:
`ph-population-rendered-c4851e54950f47c2906cd60777abc7b0` (four),
`ph-population-rendered-a3e8f8eff1924e47935c83a7acd608c7` (five).

The local ABBA posture comparison uses the final owner with its ordinary
compatibility path versus its prepared path over identical native inputs. It is
not an old-build benchmark. The initial independent measurements recorded
57,603/51,435 us headless and 57,294/51,073 us rendered for 1,000 operations per
path (about 11% less scoped preparation time, roughly 6 us per operation).
That small local saving does not translate directly to a whole-frame percentage.

## Profile and final audit

The after-change five-rat debugger profile also passes all 88 course assertions.
Normalized diagnostic player `physics_step` cost is **4.2765 to 3.9479 ms/update**
(about 7.7% lower); its `_advance` child is 4.0422 to 3.7231 ms. These are inclusive
nested measurements under debugger overhead, not independent additive costs or
the natural-frame FPS result. The before capture's runtime/data/engine bytes
match the fresh baseline exactly; workload differences still limit attribution.

| Diagnostic calls per physics update | Before | After |
| --- | ---: | ---: |
| Current player ground-context projections | 6.08 | 4.16 |
| Placement volume checks, including inherited consumers | 30.20 | 24.73 |
| Placement query construction | 53.39 | 48.79 |
| Climb identity/fingerprint preparations | 2.77 | 1.39 |

The route count itself was slightly higher in the after profile. Required sweep
semantics are preserved; the directly controlled checks establish the same
per-route full sweep with fewer identical endpoint reads. The combined evidence
supports cheaper player preparation, while the current natural-frame comparison
does not establish a consistent overall FPS gain or sustainable stair crowds.

`verification.json` audits all nine owned roots, all focused unit logs, current
after-source identities, baseline engine/classic/effective-source equality, exact
witness/activity hashes and the reused profile's matching before-code identity.
The actual climbing launcher redirect is checked against its original with only
the stated project/output-root substitutions. Final gameplay trace SHA-256 is
`83CD464B81205CD032E1F814F458B5A738B28E8B70D381FFAFC052735EC4D68E`;
activity SHA-256 is
`F7E366CA6726BCEB5585B7AFC22371665E45A1323995DF78E8DCBD19B6A317EA`.
No production or maintained course source changed during a guarded launcher.

After all jobs exited and ordinary engine/decoder inventory was empty, the nine
exact owned roots were compacted/audited. Removed 149 disposable files /
9,186,883 logical bytes; verified 95 archived unique input members and 209 retained
evidence hashes. Reports, the failed sustained-motion repeat, unique inputs,
before-source snapshots and captures remain. Large JSON evidence retains exact
bytes/hashes under transparent compression (97,591,736 logical bytes; allocated
savings unmeasured). The reused prior profile root was excluded from cleanup.
No copied project, full build or export was created. See `cleanup-verification.json`,
`development-cache-cleanup.json` and `evidence-compression.json`. Source review
passes `git diff --check`; changes remain uncommitted.

## Deferred obligations

User playtest, parent/PH acceptance and joint milestone obligations stay open.
Comprehensive verification, broad mod/native SAVE/traversal/platform matrices,
release comparisons and all Windows exports are **deferred, awaiting explicit
user instruction and authorization**. No performance or readiness gate is waived.
