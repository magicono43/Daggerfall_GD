# Countermagic, utility and movement delivery ledger

Issued assignment: [implementation prompt](../handoffs/MAGIC-COUNTERMAGIC-UTILITY-MOVEMENT-PROMPT.md).
Session start **2026-12-10 01:27:02 EST** at HEAD
`31ef7f81242971e9d281bd774fec167d38fd91a4`. Initial user work: the untracked
handoff only. Changes remain uncommitted. No parent or milestone acceptance.

**Stop time: 2026-12-10 08:19:42 EST** (6 hours52 minutes40 seconds elapsed).
All available-provider implementation, focused verification, mod review/repairs
and cleanup described here are finished. Full cross-location Recall and the
explicit unsupported actor/provider integrations below remain unfinished; no
parent acceptance or full-assignment completion is implied.

The user explicitly authorized testing windows/environments. Comprehensive
feature/project checkpoints, broad regression/stress/platform/corpus sweeps and
Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**.

## Per-family progress and dependencies

| Family | Implementation / focused evidence | Remaining integration or gate |
| --- | --- | --- |
| Castable absorption / reflection | Implemented / targeted-verified; real entry-level interception, finite return chains, shared NPC costs and defenses | Later unsupported source/defense families remain outside this delivery |
| Dispel Magic / Cure Paralysis | Implemented / targeted-verified; stable bundle provenance, paid cancel/stale-safe stock picker, own/external selective removal, suppressed paralysis cure | Item/constant-source suppression adapters remain unavailable |
| Light | Implemented / targeted-verified; one nonblocking source-owned candle, overlap/removal/expiry, native restoration | Human visual acceptance remains open |
| Normal / True Invisibility and Chameleon | Implemented / targeted-verified; real sensing, source composition, accepted direct/DOT hostile application break and NPC choices | Human feel acceptance remains open |
| Detection | Implemented / targeted-verified; loaded-location actor/effect/loot queries, custom Life tags, compass/aura and truthful unavailable status | Autonomous NPC information-memory adapter not supplied |
| Charm / category Pacification | Implemented / targeted-verified; NPC per-caster durable relationships, taxonomy, attack cancellation and hostile break | Player-recipient social adapter and unrelated language/quest work remain unavailable |
| Slow Fall / Levitation | Implemented / targeted-verified; MOVE single authority, actual flight/collision/descent, native physical state and natural last-source expiry | NPC magical motor adapter unavailable |
| Water Walking / Water Breathing | Implemented / targeted-verified; real checked depth-water columns, swim motor, CHAR breath, overlapping natural expiry and genuine source transitions | Exterior surface-only provider remains separate |
| Recall | Implemented / targeted-verified for paid choice, persistent anchor, current-location exact/corrected placement and water/air shape handoff | **Real cross-location WORLD/LOC reconstruction provider is absent.** Current-location placement cannot establish full MAGIC-024 completion. |

## Breath baseline clarification

The approved CHAR-018/020 specifications explicitly left consumption cadence and
zero-breath consequences unresolved. The user answered **“Adopt DFU baseline”**
to the asynchronous clarification during this assignment. The new
`actor.breath:policy/player` declares the baseline: one decrement each twentieth
16 Hz classic update (1.25 simulated seconds), one unit per decrement, inherited
Argonian one-half restoration chance, and zero reserve through CHAR's lethal
prevention/confirmation boundary. Evidence: read-only DFU `GameManager.cs`
`classicUpdateInterval=0.0625f` and `PlayerEntity.cs#FixedUpdate` tally/reset.
No Unity RNG or zero-sentinel refill is copied. The absent guild DeepBreath
benefit is not fabricated. Policy/runtime is project-authored; behavioral
reference retains DFU MIT provenance.

CHAR owns current reserve and a fractional decrement phase/content signature;
MOVE supplies actual physical submersion; MAGIC supplies current protection.
Source overlap cannot consume extra breath or repeatedly refill. A genuine last
source ending underwater invokes the publication-only CHAR transition; hydration
does not invoke it. Supported alternate `preserve` policy skips that refill.
Consumption RNG uses CHAR's existing named progression source. Assigned racial
draws and a pending lethal result survive only their unfinished activity intake;
acknowledgement releases them. No completed action history is added.

## Focused verification

Family reports retain full commands, expected/actual assertions, exact engine,
classic and source identities, native inputs and reviewed captures:

- [Countermagic/Cure/Dispel](MAGIC-COUNTERMAGIC-2026-12-10.md): headless110,
  rendered125, interception64, external Dispel32, NPC18, native32 plus separate
  cold-reader11, mod review22, zero-value20 and invalid candidates3+3. A final
  strongest-source/AI-cap follow-up reproduced the defect then passed201 real-cast
  assertions after repair.
- [Utility/social](MAGIC-UTILITY-SOCIAL-2026-12-10.md): real casting, sensing,
  custom detection/representation, source/native/relationship and NPC tests;
  rendered96, NPC16, class21, invalid1, native111, exclusive crowd12, DOT44,
  actual physical/social joint90 and maintained periodic basic54. Earlier independent basic92 remains scoped
  evidence for its recorded iteration.
- [Traversal/Recall](MAGIC-TRAVERSAL-2026-12-10.md): headless Recall143,
  rendered146, native flight39, invalid1. Scoped reuse of the rendered report is
  independently proven against the unrelated absorption zero-value guard.

Water's maintained `verify_magic_water.ps1` uses a DATA-authored flooded PH chamber
and actual geometry, paid casting, MOVE, CHAR and native participants. Only the
water volume/test balance and fresh-entry pool setup are controlled. The fixture
does not supply a substitute water motor, breath owner or teleport executor.

All selected water reports below passed engine error/exit and exact-input guards
at execution. `magic-water-audit/verification.json` additionally compared their
runtime inputs with the final production files. Later test-only additions extend
the same fixture with the independent natural-expiry course; they do not change
the earlier courses' behavior. Historical failed/drifted iterations remain
separate evidence, not claimed as current global source-exact passes.

| Mode / stage | Assertions | Exact run-root suffix under `main_project/tests/.runs/` |
| --- | ---: | --- |
| Rendered Recall/water |89| `magic-water-rendered-d56370607c8c402da3afe7b8594b8342` |
| Headless protected native restore |62| `magic-water-headless-4a60e077bb4d4d76b690e0caa43b4bde` |
| Headless ordinary fractional-breath native restore |32| `magic-water-headless-d021124522fb4ef8852d84421ac7ba48` |
| Headless modded zero-breath lethal outcome |11| `magic-water-headless-67d8d7e2a60f4f3ea74ed5e3a09219ee` |
| Headless invalid breath-cadence candidate |1| `magic-water-headless-ddd116f5b5c345f3b33dc953b0a13b86` |
| Headless natural overlapping water/air/flight expiry, final production |47| `magic-water-headless-579c2fc48761454693d2d4e15d67ab9e` |

The water courses establish actual standing-Walk swim-speed substitution, distinct
ordinary/magical breath, overlap and once-only final removal in air/water, real
swim-to-dry Recall with a current full capsule and unchanged paid pools/breath,
actual native protection and fractional decrement continuity, real drowning/death
and processing release. Water native checks are in-process SAVE/reconstruction;
the separate cold reader belongs to the counter source course. Physical keyboard
and controller hardware testing is not claimed.

The final47-assertion expiry run passed exact final production/input hashes after
the DOT and counter composition repairs. It advances actual TIME to first/last source deadlines while
retaining the actual physical water/air pose, verifies one full underwater reserve,
no nonlast/air refill, renewed ordinary depletion, final Levitation expiry and a
new bounded falling segment. Earlier selected water reports remain source-exact
for their recorded execution; their scoped reuse after the final DOT-specific
repair is explicit in `magic-water-audit/final-source-review.json`. Subsequent
changes are the new fixture/launcher expiry branch, accepted-DOT-only code in
health/utility/encounter consumers, and counter-only candidate/cap predicates in
the timed owner. These water courses cast no DOT and have no active counter
sources; their existing branches are unchanged. All other production inputs match. This is not
a claim that every historical whole-file hash is still current.

## Concluding mod support review

Performed under the explicitly requested `review-mod-support` skill, with repairs
and maintained boundary coverage. Family contracts describe supported custom IDs,
source policies, package/loose precedence, atomic rejection, native compatibility,
detached point queries and unchanged script privileges. The root integration
review repaired:

- The AV Light loop bypassed detector query cadence; the narrow light projection
  now avoids repeated actor/loot scans. A real required-query failure displays
  “Detection unavailable” and differs from a valid empty result.
- A moving swimmer's environmental ray hit its own capsule. MOVE now explicitly
  excludes only that body RID through the real LOC query/override boundary;
  solid and foreign geometry checks remain in force.
- Restored unprotected breath used canonical integer policy numbers against raw
  integral DATA floats. CHAR canonicalizes the recovery policy once, with a real
  fractional-phase native regression proving subsequent depletion.
- Paid choices can suspend before NPC MOVE after sensing already advanced. Native
  cached observations now validate against their authoritative sensing clock in
  live capture and cross-owner saved links; future samples still reject.
- Paid Dispel/Recall pickers now render as exclusive stock modals. NPC adapters
  for these choices reject before payment. Exact arrival-phase authorization,
  scoped callbacks and current destination shape protect Recall commitment.
- Global strongest selection could suppress an eligible counter behind a stronger
  source with different school/self permissions, before live absorption strength
  was evaluated. Counter records now reach their per-delivery resolver together;
  it chooses the strongest currently eligible source with stable ties. Counter AI
  also honors the common128-source cap. Actual mixed-permission wards and126
  additional real contributions verify selection, refund and full-cap behavior.

Further family-specific findings/fixes and their precise validation are in the
three linked reports. The initial hostile-DOT admission classification follow-up
is now repaired and verified: an accepted new source or genuine duration extension
has one internal consequence; initial/later health pulses remain periodic and
cannot break renewed concealment/peace. Lost acknowledgement reuses the same
admission, with no repeated health pulse, source extension, RNG or public health
cue. The DOT44 course and existing periodic basic54 passed independently.

The physical/social90 course closes the newly added COMBAT boundary directly:
actual positive-D0 player damage fully spent by a real Shield still breaks Normal
concealment and applicable peace while True survives; stale/spoofed notifications
reject. Paid Pacify cancels actual autonomous melee and spell windups before their
unfinished release, preserves already committed interval/cost facts, and prevents
later stale hits. An already released original NPC projectile survives subsequent
pacification and damages the player while current NPC peace survives. This uses
production owners and authored guaranteed fixture gates, not direct calls that
pretend to be a physical outcome. Human hardware/feel acceptance remains open.

Exclusive focused scaling used the complete current adapter/classic composition
and all41 real loaded PH residents. One hundred detector queries took217,920us
(about2.179ms/query), with definition-index builds unchanged at1. No competing
engine job ran during measurement. This records observed cost without inventing
a budget or claiming broad stress/startup/platform qualification.

## Changed files and state boundaries

The uncommitted diff contains MAGIC definitions/costs, shared casting/admission,
counter/utility/traversal/Recall owners, timed/native source provenance and
eligibility; MOVE ground/flight/swim/placement/native consumers; CHAR breath and
activity; LOC self-excluding environmental queries; NPC sensing/relationships,
classifications, spell choices/cancellation and native clock associations; AV
candle/detector/enemy presentation; stock paid-choice modals; DATA/content/text,
PH grants and maintained fixtures/launchers. The PH book preserves its original
nine spells and adds22 qualified review spells. Unsupported classic spells are
not unlocked. The handoff and user work remain preserved.

Current timed native v4 includes spell origin/bundle provenance; MOVE native v5
includes supported traversal posture/state; `base/recall` owns its current anchor.
Sensing owns persistent per-caster peace. Current CHAR breath includes a fractional
phase/content signature only while useful. New states have owner/purpose/consumer/
release contracts; unfinished choices/settlements block capture. Restore does not
recast, pay, refund, emit completed cues, renew relationships, refill breath or
teleport. No completed-action history or unrequested save migration is added.

## Artifact cleanup

No copied game builds or exports were created. Exact inactive water roots had18
reproducible D3D12 shader caches (2,454,720 logical bytes) removed after containment,
no-reparse and exited-process checks; all source identities, reports/logs, actual
mod/settings/native inputs and reviewed captures remain. Later expiry roots are
headless and contain no shader caches. The water audit records exact paths and
verified absence. Counter cleanup compacted its39 owned roots with verified input
archives/evidence; traversal removed12 caches/1,636,480 bytes and verified412
retained files; utility removed24 caches/3,104,820 bytes while retaining compact
inputs/evidence. Family reports link the exact plans and inventories. Unrelated
roots, real player storage, external/reference/base data and installed tools were
excluded. No active or uncertain output was deleted.
The two counter composition follow-up roots were separately compacted with exact
owned exited-process evidence:50 payload files/137,077 bytes removed,50 archived
input members and16 retained evidence hashes independently verified. Other active
utility roots were explicitly excluded.

## Deferred gates

Full cross-location Recall remains pending its real WORLD/LOC provider. Full
parent tasks IMP-033/034/058/064/040, milestone acceptance and human acceptance
remain open. Broad checks/exports are deferred as stated above, not waived.
