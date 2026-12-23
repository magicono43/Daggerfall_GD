# Privateer's Hold moving mechanisms, remains and departure

The [December 22 assignment](../handoffs/PH-MECHANISM-ENEMIES-REMAINS-AND-EXIT-PROMPT.md)
covers the delivered PH boundaries of IMP-042, IMP-021 and IMP-025 at
2c7054d. It leaves PH and M2 closed. Windows Godot 4.7.2.stable.official.ed1daf0bf,
stock import cache, fixed zero seed, DATA opening clock, isolated DEV-014
storage and 60 FPS cap. Start 18:33 EST, end 19:32 EST on December 22 (UTC−05:00).

## Design and starting observations

At this revision MOVE's contact and Jolt's proxy can describe different
positions. Filtering an overlap result alone loses later solids at saturation
and cannot recover a second hit after a first-hit cast. Repeating casts for
each encountered actor would multiply queries, especially for a many-triangle
member. Use the existing MOVE enemy binding to maintain scoped physics
exclusions for the lifetime of that exact population. Pay registration cost on
membership changes, apply only during qualified motion, and leave other
collision consumers unchanged. An independent actor query still owns the
player and unrelated occupants. Preserve the static idle proof. Test the
same three versus twelve member selector, then vary actual local enemies and
attached corpses during the same lift travel. Expect some RID copy cost as
membership grows. Keep a bounded current attachment and refresh existing
targets from committed motion. No global target rebuild per motion tick.

For the one-off rollback and reveal checks, prove required collision against
the current layout and door state. Do not introduce a permanent relaxed
layer or a continuous whole-layout validation. Checked the delivered chain
301 → 304 → 303, LOC's activation and endpoint clock, MOVE carry, Jolt,
visit preflight, deferred destination, covered synchronous publication and
reconstruction before editing. The guarded RDB mappings and original resources
remain as [measured](IMP-042-PH-THRONE-LIFT-2026-12-10.md#source-trace-and-baseline).

All crossing roots below are under `main_project/tests/.checks/ph-crossing-`
and use `verify_ph_crossing.ps1 -Mode <mode> -Focus <stage>`.
Before product edits, headless runs gave these independent observations.

| Stage and suffix | First result |
| --- | --- |
| remains-closed 4978d49a68a3449cb60358e589284b2d | 75 checks passed. Injected pending static remains refused before provider. Pause retry, exit, outdoor walk and return succeeded. |
| remains-open c062f5f0d12a440b82cc4865e83fec93 | Failed. Actual bat enemy-3 over 304 at (42.04,26.5,−25.2), StaticBody3D, handling mechanism. LOC rejected moving support before the injected readiness fault. Unsettled visit, no provider or join. |
| remains-settled 7458d231f7524c149543df629212cca6 | Failed even with settled static remains. Destination started, source or coverage changed before join. Did not reach the injected publication fault. |

Both failures first lost WORLD playable at LOC registration. Geometry,
ground, spatial frame, MOVE position and serial and source residency all
passed. The source remained dungeon visit m2-visit-session-2, destination
discarded, phase recovery. The player's log alone cannot identify that
collider, species or failing predicate. IMP-057 terrain publication was
not implicated. The static restriction and the newer rollback check
are independent.

Baseline `tests/.runs/performance-headless-6b3f6deabf4c4590a1f94cf9f093eef1`
passed 12 checks. Active 3 mean 399.70 µs, p95 444 µs. Active 12 mean
566.37 µs, p95 602 µs. Each level measured 100 samples.

The fourth control, `remains-control` headless
`d906a2117dfd485a874a6a6e959bfd7e`, passed 71 initial assertions with
the closed leaf and settled thief. It reached the deliberate late fault
and returned to play. A separate read-only 18 mm slab proposal against
bat enemy-3 was obstructed by the **current MOVE pose**, before the
native proxy test. The two warnings alone never distinguished these
three causes. Earlier registration and placement failures above are
preserved as observations of the starting tree.

## What changed

The [decision](../../design/GAMEPLAY_DECISIONS.md) LOC-016-D04 refines
the enemy population covered by D02. Existing game code and supplied
original geometry are the baseline. No new library, data source, asset,
license or script hook. The policy defaults are project-authored under
the user's direction. No classic executable or DFU equivalence claim.

* WORLD verifies the original geometry, ground, captured MOVE pose and
  frame, then live assignment, LOC registration, spatial currency and
  residency after rolling back the actual provisional work. The short
  diagnostic keeps the initiating reason and the first failed rollback
  check on the terminal result. A refusal with an intact source ends its
  own cover, input suspension and holds. Genuine loss stays covered.
  The pending check is upstream of provider preparation. A late visit
  fault is after placement, before irreversible publication.
* LOC checks the expected ordinary door layer against the exact placed
  state, shape, body and space on active and staged layouts. The final
  local transform is flushed in the same tick. It retains the dungeon's
  required shape references only for that incarnation. An exterior step
  never scans every compound triangle or dungeon shape.
* MOVE removes only registered enemy RIDs for the current scope and
  layout before querying a passing member. The earlier current-capsule
  and native obstruction checks both remain available under `block`.
  Rider routes still test the player's whole capsule against current
  enemy positions, then exclude the stale proxies from that same cast.
  Occupied ordinary doors still wait. No change to AI targeting,
  disposition, damage, projectile layers, player movement or links.
* A motor may exclude an already intersecting, admitted member during
  one synchronous plan. Each subsequent plan, save and reconstruction
  proves the overlap anew. Unknown contacts and saturated queries fail
  closed. MOVE owns the enemy index until death, removal or retirement.
  LOC owns motion state until endpoint/reset. AV and interaction targets
  follow the COMBAT member index until visit or session release.
* COMBAT retains the captured death pose and exact support candidate
  during first placement, then a single current member-relative fact.
  MOVE checks the full remains box, actual contact, central witness and
  slope. Support motion updates only indexed bodies on changed members.
  A shared frame is attested once per changed member. No integrated
  deltas, replay, new transfer, permanent acknowledgement or position
  history. The current detector revision and target incarnation replace
  prior values. WORLD translates presentation and bindings together.
* [Native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md) checks the settled
  placement against the prepared LOC definition, visit, member, travel
  range and upward triangle. MOVE validates current physics after
  hydration and before reveal. Unsettled work still blocks SAVE and
  departure. Ordinary static placement remains a distinct branch.
  See [corpse preparation](../CORPSE_PREPARATION_CONTRACT.md),
  [LOC](../../../main_project/scripts/loc/MECHANISMS.md) and
  [MOVE](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md).

## Controlled scope and entry

The focused [crossing cases](../../../main_project/tests/ph_moving_remains.gd)
share the existing PH scenario and production session shell, controller,
DATA and geometry owners. The short approach supplies a checked Recall
anchor at the lower deck or arch. The fixture supplies selected enemy
poses and the lethal CHAR prerequisite. Opening an ordinary door and
the lower lever for descent use the real interaction ray from a controlled
eye. Ascent uses the stock mode key and mouse. A weapon-only bat loadout
in the writer profiles makes the exact item test deterministic. Stock
timing means the motion and corpse policies are stock in that case.
No creator replay, journey, alternate menu entry, user profile or
external write. The real created-character and load paths share the
repaired owners. A full manual character-creation playthrough is outside
this evidence. The human route below is available for that review.

## Focused results and reuse

Use `main_project/tests/.checks/ph-crossing-<mode>-<suffix>`. The
per-stage JSON, fixture, source identity, stdout, stderr, engine log and
exited-process records identify the inputs and outcomes. Each fresh
`remains-read` uses `-ReadRun` with the corresponding writer root and
a new Godot process. Test-only helper changes for unrelated stages do
not invalidate those results. The sandbox reports the existing Windows
root certificate store warning. No network input is needed.

| Stage | Mode and suffix | Observation |
| --- | --- | --- |
| remains-settled | headless 4b0e4d44d973488abca17bd5f9d41363 | 73 passed after the registration repair. The deliberate visit fault now occurs at the join. |
| remains-control | headless 209b4e5555dc4e04a6b536144e446d0c | 73 passed. Same current bat proposal now passes. Closed, settled source rolls back, retries and returns. |
| remains-open | headless b337fc4d9049429f9f93421c17ecaa56 | 77 passed. Real slab selection no longer fails. Injected pre-ready failure stays retryable. |
| remains-loss | headless 822424d561c64cf7b55ea8841623335f | 14 passed. Removing WORLD's source ticket during held preparation preserves the initiating cancellation and identifies geometry as the rollback failure. One focused discard choice, held SAVE and simulation, explicit close. |
| remains-settled | headless ab2d0168b9b64600b0ee5d569d29fe8e | 85 passed. Disabled leaf or deck shape, wrong layer and stale ticket rejected. Open and closed sources distinguished. |
| remains-unsafe | headless ab421a80d2374f6495f5514dbf813af9 | 13 passed. Lose the destination after committed publication, before control. One boundary, covered recovery and explicit discard. |
| disposition | rendered 247d0bd2bf1141a9b2f9daad38f95bf8 | 222 passed. Existing open-door, settled-remains and late visit refusal course, including exact custody, retry and return. |
| remains-open | rendered 5debc3594c5c490d979e5ad776a6b46d | 82 passed. No provider, placement or boundary on pending refusal. Same door states, time, visit, pose/serial, actors and inventory. Registered, playable, idle and in control. Actual pause retry settles the same death. One successful exit, exterior walk, fresh visit. |
| origin-stock | headless 861b8601999143e18edbd63f1c1e1c98 | 62 passed. Clean stock short arch comparison. |
| remains-ride | headless d1a9e1f3982a42fdb92c3a970883acca | Setup failed at a 27.42 m start. Corrected to 27.41 m and required the actual lower contact before activation. |
| remains-ride / remains-read | headless a5bba9c3921a444a8004036e6aa3625e | Initial 31-check writer. First two readers found the second bat between the eye and body centre. Preserved LOS and waited for separation. Third reader proved loot but stopped before the arch because support was still attached. Added a checked walk to the east landing. Final 68 passed. Archived reader attempts remain separate. |
| remains-ride / remains-read | headless 5ae049240c73474bb3c8e5ebbce9e16d | 49 / 74 passed. Stock timing with separate static thief. Live overlap, door, body, player and static support restored exactly. The marker rose another 0.6103 m. Real Grab, one transfer, repeat rejected, empty detector result, 1.55 m exterior walk and one retained item on re-entry. |
| remains-motion | headless 791e0feaea8d4e8fb097331fabdd50f5 | Found same-tick registration lag on the newly pending ordinary leaf. Flush the transform after its local motion. |
| remains-motion | headless ec721670429e438aaabe3799237a5435 | Pending leaf passed. Initial expectation of an entirely clear descent failed. |
| remains-motion | headless 1d5b488e3dae4baea11019d489a0230c | 64 passed. Actual enemy-13 at (42.0228,26.55746,−26.4795) under the rider at (42.2,28.37929,−26.59). The player's blocked sweep requires the wait. Side step restored descent with one resume cue. |
| remains-motion | headless e205f28ea7b2453da040b1e26e49dde7 | 66 passed. Actual rebase also preserved the relative support, AV root, query area and reach binding. |
| remains-motion | headless 921f31eaae764c758e5975cb149d404f | A thin off-centre ledge blocked the original full box, yet a retry 100 steps into descent could skip it. Recheck both parts of the path from the captured pose. |
| remains-motion | headless 57ee5a55b825417c9ca979b512c68ac8 | Invalid run. The new dynamic layout-offset expression needed an explicit Vector3 type. |
| remains-motion | headless 6636986293fa46d8be9cb133844f3a6d | 72 passed. Persistent ledge refused with `corpse_route_obstructed`. Removing it let the same death settle on the same member, then all four returned. Shift preserved body, area and reach. |
| remains-ride | rendered 3dc4156ba37a4746b84b4c4adc8d3b89 | 50 passed after the initial sweep correction. Overlapping bat, separate static death, native facts and forged-support rejections. |
| remains-block | headless b795d5ac784747c39d99828f5d49a15d | 18 passed. Installed package actually stopped slab 304 at +0.1723 m on the current bat. One blocked cue. Motion resumed after clearance. |
| remains-review | headless 7f326796b2274402bffcd40927f43155 | 15 passed in first bounded publication review. |
| remains-loose / remains-read | headless 4a684d1879434855ba5c2da71d53355f | 44 / 69 passed. Loose winner, changed travel, altered remains, real fresh load, loot and return. |
| remains-loose | rendered 41dbb1716ccd4d8a8b58be8487642f23 | The later save point hit `unfinished_native_enemy_attack`. Kept the refusal. Reused the lift fixture's bounded wait for natural combat settlement. |
| remains-loose / remains-read | rendered e6de30cd600c421b8a16e147692b74e0 | 48 / 77 passed. After 42 more physics frames the stock save committed. Settled marker Y 27.00077 → 29.87256 m, beyond the changed 2 m drop. Fresh reader advanced another 0.4882 m. Actual ray and one item transferred under normal sight. Open door exit, exterior movement 1.48 m, clean return. |
| remains-review | headless 9e595200a0b74d90b0d1377246a781d2 | Closing review, 25 passed. Installed and loose error attribution, atomic failure, recovery, stale candidate, legacy replacement and restart. |

### Player standing on the marker

The last reader edge case used the same production rider but walked over the
fresh marker before saving. The first headless setup
`c0b4e505b90e4048bd9dd02607772a8a` did not establish physical overlap.
Staging the second bat after walking and explicitly querying the actual
player capsule established the required contact. In headless
`e79d7f25decd443a972acefa7c07242e`, the 50-check writer saved at
(42.08266,28.48692,−25.19195) m above the nonblocking body at
(42.08,27.62692,−25.16). The first reader failed at base/movement
placement with `corpse_obstructed`. Its record is in `reader-1`.

The current restored-marker query excludes the already validated player's
RID from the exact session/layout binding. It still requires the real deck,
slope, volume and all other solid clearance. Initial and pending placement
retain their player check. Loading the **same generation** in another
headless process passed 76 assertions. The player was still standing on
the body, stepped away, reacquired the target 0.9872 m farther up, took the
item and returned through the arch. This follow-up changes only settled
marker validation. It leaves the mod attribution, route work, earlier
custody, motion timings and preflight evidence applicable.

The independent rendered stock pair
`a1c62237359743c0a5f2122bfee8b761` passed 51 writer and 80 reader
assertions including actual overlap underfoot, the unchanged static
corpse, a live overlapping bat and the same 0.9872 m lift advance.
[Before stepping onto it](../../../main_project/tests/.checks/ph-crossing-rendered-a1c62237359743c0a5f2122bfee8b761/moving-body.png)
and [after stepping back on load](../../../main_project/tests/.checks/ph-crossing-rendered-a1c62237359743c0a5f2122bfee8b761/restored-body.png)
the same visible marker stays on the plate. This is the last stock check.
The separate changed-content run above used the earlier unobstructed
rider position. Its policy and pose validation are unchanged.

The first-sweep follow-up changes only initial qualification. It invalidated
the earlier first-route observation, rechecked with descending held work,
positive drop and negative separation. It changes neither settled SAVE
decoding nor the restored target, inventory, static branch or crossing.
The independent readers above identify their actual writer generations.
The rider checks after scoping motor scratch and flushing the local leaf
cover those runtime changes. Source identity warnings for concurrent fixture
edits involved independent selectors or strengthened follow-up assertions.
The ledger retains earlier failures, intermediate counts and actual rechecks.

### Motion and collision witnesses

Stock 301 → 304 → 303 uses the authored lever, slab and seat. Source action
order, 0.9 s control and 5.2 s / 5.6 m translation remain unchanged. The
bat was in the sweep and retained its health without a blocked cue. The
controlled intersecting kill put its centre 0.18 m inside the deck. A
second live bat intersected the deck in both the writer and fresh reader.
The reader saw a real bat occluding the sight line and waited for a valid
ray. Existing body, AV, targeting area, current binding and detector then
agreed. Old rays and a second Take were rejected. Leaving after walking
off the top retired the old visit and the attached body.

The PH physics case puts a pacified thief and a flying bat into actual
deck contact. Both move from X 41.68 to 41.00 m. The real wall limits the
thief to X 40.7968 m and blocks flight. The stationary deck stops the
thief at X 41.20391 m and rejects flying re-entry. A stale proxy is
insufficient to stop either rider provider after current clearance.
The real panel passes the enemy and waits under the blocking override.
Ordinary closure stays pending on layer zero until the occupant clears.
The controlled Jolt case also keeps an unbound CharacterBody3D solid
and finds a later wall behind the ignored first hit.

### Rendered inspection

Windows D3D12 Forward+ on Intel UHD Graphics 630. Reviewed the
[stock deck](../../../main_project/tests/.checks/ph-crossing-rendered-3dc4156ba37a4746b84b4c4adc8d3b89/moving-body.png),
[pause retry](../../../main_project/tests/.checks/ph-crossing-rendered-5debc3594c5c490d979e5ad776a6b46d/retry-remains.png),
[changed lift](../../../main_project/tests/.checks/ph-crossing-rendered-e6de30cd600c421b8a16e147692b74e0/moving-body.png),
[restored target](../../../main_project/tests/.checks/ph-crossing-rendered-e6de30cd600c421b8a16e147692b74e0/restored-body.png),
[loot window](../../../main_project/tests/.checks/ph-crossing-rendered-e6de30cd600c421b8a16e147692b74e0/moving-loot.png)
and [released exterior](../../../main_project/tests/.checks/ph-crossing-rendered-e6de30cd600c421b8a16e147692b74e0/exterior-control.png).
The body stays on the deck while the lower hall recedes. The passing
live bat can visibly overlap it. The existing pause option is readable,
the weapon is in the remote pane and control returns after the fade.
No player-facing text, UI styling or sound resources changed. Cue
assertions concern the actual blocked/resumed events, without a new
audio playback or DFU UI qualification.

## Exterior corpse visuals

**December 22, 2026 follow-up on `47036ce`.** A player leaving PH saw
several remains hanging over the meadow. During a real exit COMBAT
retired the death associations, then AV synchronized an empty roster.
Its scene roots belonged to the still-running session. They stayed at
the dungeon positions after LOC switched layouts. This same omission
is present in `120e11d` (December 20), before terrain publication and the
lift change. The earlier control check covered departure, custody and
targets. It could miss a sprite outside the initial camera view.

[COMBAT](../../../main_project/scripts/combat/corpse_preparation.gd)
now emits `remains_released` from the existing per-death removal loop.
[AV](../../../main_project/scripts/av/corpse_visuals.gd) discards the
corpse's local message flag and frees the matching actor and corpse root
synchronously. The refusal path removes nothing. The extra work is one
notification and indexed removal per departed death, without a new
per-frame scan or a teardown history. Image reuse remains session scoped.
[Custody, settlement and SAVE](../CORPSE_PREPARATION_CONTRACT.md) are
unchanged.

[The maintained case](../../../main_project/tests/ph_moving_remains.gd)
uses controlled deaths, one thief on a static floor and one bat on lift
304 at (42.04, 26.55, −25.2) m. Both original roots survived the refused
exit. Before repair the successful retry had zero active deaths, two
scene roots, two visual entries and two notice flags outdoors. After
repair the [pre-reveal check](../../../main_project/tests/ph_crossing_cases.gd)
found zero of each. Weak references confirmed actual release. Walking
outside and returning to a fresh visit did not bring the old markers back.

Compare [before](../../../main_project/tests/.checks/ph-crossing-rendered-74937b60f59d468e80f15bd4452d0df0/exterior-deck-sightline.png)
and [after](../../../main_project/tests/.checks/ph-crossing-rendered-1b9d482259cc44fe958d50abc76f7f5a/exterior-deck-sightline.png)
at the same player position (67.60624, 0.885, −65.56498) m. Check the
sky just above the reticle to the left of the tree. At 1152 × 648,
the distant bat occupied 17 dark pixels around (576,286). In the
rectangle x 556–596, y 240–292 the number of pixels with blue below
185 fell from 17 to zero. This is an offline observation of these two
captures. The regression assertions use object lifetimes.

Run `& ./main_project/tools/verify_ph_crossing.ps1 -Mode <mode> -Focus <focus>`.
Each ID completes `main_project/tests/.checks/ph-crossing-<mode>-<id>`.
Same Windows engine, GPU, seed, DATA clock, import cache and isolated
settings as above. The two readers used `-ReadRun` with their own new
roots. Each copied the witness and eight hash-checked settings, save and
override inputs from its earlier headless writer. The original archives
and player storage remained untouched.

| Mode and focus | ID | Outcome |
| --- | --- | --- |
| headless remains-settled | f324062a01db459d8f7a77dd3370e6c3 | Reproduced both stale nodes before reveal and outside. |
| rendered remains-settled | 4a2fb3bac8a041508178f6c05d0a1516 | Same failure. The tree obscured the first view. |
| rendered remains-settled | 74937b60f59d468e80f15bd4452d0df0 | Same failure after adding a short walk for a clear view. |
| headless remains-settled | b3bf85dc4def46fe8e2c1b52847c1702 | 96 passed. Refusal, retry and fresh visit. |
| rendered remains-settled | 1b9d482259cc44fe958d50abc76f7f5a | 99 passed. Same meadow view, clear sky. |
| headless remains-open | bfdf4ebca1be425a894fa9f47d7346b9 | 87 passed. Pending death, pause retry, exit and return. |
| headless remains-read | 88e79db9889f4313b3b9ff728de84a5b | Inapplicable setup. Writer `5ae049240c73474bb3c8e5ebbce9e16d` puts the rider beside the body, failing the current overlap prerequisite before the exit. |
| headless remains-read | 13d2ac3a12394f48bb3958cd5ab8cf97 | 77 passed with writer `e79d7f25decd443a972acefa7c07242e`. Stood over the body, stepped away and looted once. No markers at reveal. One item retained on return. |

[Cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) covered
these eight roots only. Checked process exits, inactivity, containment,
reparse points and exclusive access. Kept the reports, logs, screenshots
and 34 inputs in eight entry-hash-verified `remains-inputs.zip` archives.
Removed loose duplicates and 53 disposable runtime files. Retained 100
files, 3,032,289 logical bytes, zero builds. The known headless Windows
certificate store diagnostic did not affect these offline checks.
No change to prior acceptance, comprehensive verification or export gates.

## Performance and publication

These exact roots are relative to `main_project/tests/.runs/`.
`verify_performance.ps1 -Mode headless -Case scale` ran before the repair
and again with the repaired motion path. The later retry-only change
does not run in this selector. Both runs passed 12 assertions. The
[offline comparator](../../../main_project/tools/compare_performance.ps1)
matched active-3 baseline and candidate, then active-3 versus active-12
in the candidate with `-Growth`. Same existing import cache, cap, fixture
`lift-v2`, input, warmup 10, 100 operations, 58 ordinary doors, one
player and built-in probes. Each operation still moved three members,
made six exact checks and committed once.

| Headless root | Active members / available | Mean µs | p95 µs |
| --- | --- | ---: | ---: |
| performance-headless-6b3f6deabf4c4590a1f94cf9f093eef1 | 3 / 3 before | 399.70 | 444 |
| performance-headless-063a5e6ca7dc4a28810a2b4801dcbe0f | 3 / 3 after | 390.41 | 393 |
| performance-headless-063a5e6ca7dc4a28810a2b4801dcbe0f | 3 / 12 after | 564.52 | 572 |

The matched mean changed by −2.32%. This is one advisory pair. Same-build
growth was +44.60%. Preparation changed from 260.63 to 356.08 µs and
commit from 118.34 to 196.96 µs as the available geometry grew. Query
cost stayed at 11.44 versus 11.48 µs. No new idle scan. The synthetic
case has no moving corpses. In the 72-check real PH run above, the
following consecutive 24-tick windows kept the rider aboard. One tick at
60 Hz moves the slab about 0.01795 m. The first activation observation
includes the preceding input tick. Each measured window commits 24
steps, about 0.43077 m. The control finishes partway through this set.

| Window | Envelope / cast / overlap / player queries per step | Coordinator mean / max µs | Source commit mean µs |
| --- | --- | ---: | ---: |
| One live bat | 1 / 1 / 3 / 8 | 2621 / 2859 | 173 |
| Three live bats | 1 / 1 / 3 / 8 | 2789 / 3053 | 176 |
| One body pending | 1 / 1 / 1.08 / 8 | 2905 / 3085 | 297 |
| One ready body | 1 / 1 / 1 / 8 | 2974 / 3407 | 301 |
| Three ready bodies | 1 / 1 / 1 / 8 | 3208 / 6321 | 364 |

Two rider calls per step throughout. The lever stops during the pending
window, accounting for the transition from two groups to one. The three
ready bodies share the committed support attestation. An earlier version
repeated it per body and averaged 456 µs for that commit window in
ec721670429e438aaabe3799237a5435. The 6321 µs coordinator maximum in the
last run included no new casts or overlap work. Maximum measured provider
preparation and commit in the whole window were 444 and 658 µs. In two
other matching windows the coordinator maxima were 2898 and 5045 µs.
The probes cannot localize the remaining one-frame variation. Different
travel phases and active AI preclude attributing total time changes to
one factor. Exclusion-array copying scales with bound enemy count, and
changing markers still cost one update per attached body. Very large
modded populations and other hardware remain unmeasured.

* `wait_revision` passed four checks in
  `performance-headless-e80a7757b91445cf94e9079bd20dbfb3` and again in
  `performance-headless-f9d0fc6e296f45699e9a1bac2fadc63e`.
* `enemy_policy` passed ten checks in
  `performance-headless-af79c267b1a04e20a353c88f5a3110f6` and again in
  `performance-headless-ca05cedd57124d74bccced3bee38e1e1`.
* `profile_launch.ps1 -Mode headless -Stage stock` passed 11 checks in
  `launch-audit-headless-bd96168f2e11466ca10f55e612c68e4c`. Reviewed
  inventory remains 75 domains, 96 resources and 40,668 records. Only
  optional fields in the existing shipped resources changed.

## Mod support review

**High impact.** Requiring exactly nine fields prevented a replaceable
enemy rule. Current v1 accepts the original complete record or the same
record with one validated field. Default passage and omitted passage
share compatibility inputs. The old enemy obstruction behavior remains
selectable. Explicit nondefaults are part of effective member definitions
and native support validation. A bad installed policy fails at the
contributing file even when a later loose patch would correct it.

**High impact.** Static-only placement, an initial retry that could miss a
ledge, stale target positions and the open-door registration mismatch
affected modified as well as stock content. Current landing, visibility,
custody, rejection and recovery witnesses are above. A stale support
ticket, wrong visit, member, placed record, local point or definition,
impossible correction and rotating lever as support were all rejected
without a transfer. These are focused detached-record and physics checks,
not a file-corruption campaign.

**High impact for riders.** A nonblocking body under the player's feet
could be saved but previously failed physical reconstruction. The
standing-marker course above now covers the actual owner boundary.

**Compatibility.** The review used the same MOD discovery and DATA intake
with the two feature adapters for malformed and legacy cases. Real launch
proved the installed and loose winners, unchanged inherited carry, content
lock and changed support across restart. A fresh registry saw corrected
loose bytes. The existing registry retained its captured files. Replaced
candidate tickets failed. The edited duration and lever label survived
unrelated policy edits. Invalid enum, boolean, null, unknown field,
MOVE-side inheritance and invalid panel choice cannot publish. Installed
errors identify `lift.block/policy.json` and loose errors identify their
own files. No new script authority or native capability.

### Minimal examples

Paths are relative to the active mod root. Use a disposable profile, enable
the folder package and restart. The following pair restores blocking
without changing the travel duration.

`Mods/Block/mod.json`

```json
{"manifest_version":1,"id":"lift.block","name":"Block lifts on enemies","version":"1.0.0","capabilities":["data.mechanism-motion-v1"],"content":["policy.json"]}
```

`Mods/Block/policy.json`

```json
{"domain":"move.mechanism","path":"policy","operation":"patch","entries":[{"id":"source-lift","value":{"enemy_obstruction":"block"}}]}
```

For a later loose winner add `Overrides/passage.json` and restart.

```json
{"domain":"move.mechanism","path":"policy","operation":"patch","entries":[{"id":"source-lift","value":{"enemy_obstruction":"pass"}}]}
```

The default `panel_enemy_obstruction` on `ordinary` is `inherit`.
To keep non-door panels blocking independently, use `Overrides/panels.json`.
The profile cannot change ordinary door clearance through this field.

```json
{"domain":"loc.mechanisms","path":"profiles","operation":"patch","entries":[{"id":"ordinary","value":{"panel_enemy_obstruction":"block"}}]}
```

For the exact changed lift used in the integrated mod tests, also list
`travel.json` in package content and `data.nonmagical-mechanisms-v1` in
capabilities. Place this contribution in `Mods/Block/travel.json`.

```json
{"domain":"loc.mechanisms","path":"layouts","operation":"patch","entries":[{"id":"privateers-hold","value":{"secret_edits":{"placement-00001/record-00301":{"motion":{"label":"Clockwork control"}},"placement-00001/record-00303":{"motion":{"duration":6.5}},"placement-00001/record-00304":{"motion":{"duration":6.5}}}}}]}
```

The loose writer also uses `Overrides/remains.json`.

```json
{"domain":"combat.corpses","path":"profiles","operation":"patch","entries":[{"id":"dungeon-bat","value":{"height":0.12,"target_center_height":0.33,"drop":2.0}}]}
```

The deterministic weapon is solely a test prerequisite. These policy
examples do not grant loot. See [DATA publication](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md)
and the [exact fixture](../../../main_project/tests/ph_moving_remains.gd).

## Short hands-on route

1. In a disposable created-character PH visit, leave an unlocked ordinary
   door fully open. At the lower hall face across the plate just left of
   the throne and hold Forward to climb the lip. Aim at the small lever
   beside the throne. Use Grab (2) and left click. Expect the whole lift
   to rise past a bat. A body in the rider's actual path can require a
   step aside.
2. Kill a bat above the plate. Watch the body stay on it as the hall
   recedes. Save during the ride once combat has settled. Relaunch with
   unchanged content and use Load Game. Aim at the visible remains and
   use Grab from clear sight. Take any available item once. Natural bat
   inventories can be empty. The controlled writer supplies a weapon.
3. Walk east off the plate at the top, approach the skull arch and use
   Grab. After the fade, walk outside and return through the entrance.
   Confirm the item remains in inventory and the old visit's body is gone.
   To inspect a recoverable refusal without damaging a real save use the
   `remains-open` fixture. Retry remains preparation is in Pause.
4. From the repository root, a short repeatable mod check is
   `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus remains-review`.
   For the rendered changed lift use `-Mode rendered -Focus remains-loose`,
   then `-Mode rendered -Focus remains-read -ReadRun <writer-root>` before
   compacting that new writer's storage. A compacted root retains the
   original inputs in its verified archive.

## Retention and limits

Checked only the 33 exact crossing roots listed above and the printed
performance and launch roots. Verified 43 exited process records, no
active Godot, containment and no reparse points. The per-root
`task-retention.json` identifies sources, hashes, child exits and retained
evidence. Preserved 378 evidence files and 228 recoverable entries in
`disposable-inputs.zip` files. Verified SHA-256 before and after retiring
343 disposable files (19,253,647 logical bytes) from those crossing roots.
Excluded only shader caches and the transient lease from those archives.
Performance and launch tools compacted their own payloads. No copied
project, export, external data, global inventory or older-root maintenance.

Earlier [lift](IMP-042-PH-THRONE-LIFT-2026-12-10.md),
[retrieval](PH-HUMAN-RETRIEVAL-2026-12-20.md),
[crossing](PH-21-CROSSING.md) and
[terrain](IMP-057-3-PUBLICATION-2026-12-22.md) checks remain evidence
for their original conditions. Reused the unchanged ITEM transfer and
arrow/equipment ownership rules, original masks for targeting and
projectiles, classic source geometry and exterior publication owners.
The changed movement, attachment, target, custody and boundary joins
have the focused evidence above. New motion checks did not separately
exercise every projectile, recovered arrow, equipment or quest variant.
Only qualified dry vertical source supports can carry bodies in this
increment. No arbitrary rotating, aquatic, crush or missing-content
recovery was added. No attempt to infer the exact lost player's session
or repair an existing save.

PH and M2 remain closed. IMP-057 and M3 acceptance remain with the user.
PH-25, comprehensive verification, broad integration, performance and
platform sweeps and Windows debug and release export builds and
qualification are **deferred, awaiting explicit user instruction and
authorization**. No readiness or milestone gate changed.

## Files for review

The two new GDScript files are
[MOVE's landing checks](../../../main_project/scripts/move/moving_remains.gd)
and the [short crossing cases](../../../main_project/tests/ph_moving_remains.gd).
The following groups include the edited callers and documentation. Names
are relative to the directory shown.

| Directory | Files |
| --- | --- |
| `main_project/content` | `loc/mechanism_profiles.json`, `move/mechanisms.json` |
| `main_project/scripts/data` | `mechanism_actions.gd`, `mechanism_plan.gd`, `mechanism_policy.gd`, `mechanisms.gd`, `DEFINITION_PUBLICATION.md` |
| `main_project/scripts/loc` | `dungeon_assembly.gd`, `mechanisms.gd`, `mechanism_persistence.gd`, `MECHANISMS.md` |
| `main_project/scripts/move` | `actor_placement.gd`, `placement_authority.gd`, `npc_kinematic_motor.gd`, `mechanism_collision.gd`, `source_mechanism_collision.gd`, `source_mechanisms.gd`, `source_support_native.gd`, `native_persistence.gd`, `interaction_targets.gd`, `world_interaction.gd`, `PLATFORMS_FEEDBACK.md` |
| `main_project/scripts` | `world/arrival_crossing.gd`, `world/local_session.gd`, `combat/corpse_preparation.gd`, `combat/corpse_persistence.gd`, `av/corpse_visuals.gd` |
| `main_project/tests` | `ph_crossing_cases.gd`, `ph_lift_cases.gd`, `ph_lift_physics_cases.gd`, `ph_visit_checks.gd`, `source_mechanism_cases.gd` |
| `main_project/tools` | `verify_ph_crossing.ps1`, `verify_performance.ps1` |
| `design_docs/design` | `GAMEPLAY_DECISIONS.md` and the LOC-016, MOVE-008, MOVE-021, COMBAT-021 and ITEM-022 feature sheets |
| `design_docs/development` | This ledger, `CORPSE_PREPARATION_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md` and task sheets IMP-021, IMP-025, IMP-042 |
