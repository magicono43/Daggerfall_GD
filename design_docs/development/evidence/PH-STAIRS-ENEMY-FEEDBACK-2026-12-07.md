# PH stair remains, corridor flight and enemy feedback follow-up

User-authorized bounded repair/feedback implementation following the PH-07 P2
playtest. Started **2026-12-07 22:51:06 EST (UTC−05:00)**, from clean commit
`f377310`. No commits, branch changes, exports or comprehensive checkpoint are
authorized. The screenshot and original player log are preserved unchanged in
`main_project/tests/.runs/ph-stairs-feedback-dev/`.

## 1. Skeleton remains on the giant staircase

The actual development player log reports `enemy-11: corpse_unsupported` at
03:44:42 UTC. This is original placement-00001/record-00112, mobile 15. All three
original skeleton starting poses admit remains. An actual voluntary descent and
ascent by source 112 reaches a valid capsule pose near a stair edge where the old
foot-origin box is obstructed; the centre-origin downward sweep finds the actual
record-00378 tread. This reproduces the faulty boundary, **not the exact recorded
unsupported subtype or the user's unrecovered death pose**.

Stock rat/orc/skeleton/thief/bat corpse policies now explicitly choose
`origin:actor-centre`, `drop:16` metres. The shared DATA interpretation governs
both live placement and native bounds validation. Legacy profiles without the
field retain their prior sole/flight-centre defaults. The captured actual shape
includes legal posture changes. Full remains-box sweep, exact death X/Z, first
real static support, slope, environment and identity checks remain; no floor,
lateral rescue, wall skipping, source replacement or actor relocation is added.
The bounded placement diagnostic now reaches Player.log when preparation fails.

Source choice: DFU EnemyDeath creates the corpse through GameObjectHelper, which
calls EnemyMotor.FindGroundPosition from the actor pivot with default 16 metres.
DFU raycasts and falls back to the actor position when unsupported. The project
intentionally uses the full remains box and retains recovery when no eligible
support exists. This is an explicit replaceable baseline under PROJECT-DATA-D01.

## 2. Corridor bat and ceiling

Original bat record-00006 reproduces the stall on original stair record-00057,
model 61218. Before repair it stops near `(3.453,9.448,-17.211)`; its full capsule
is clear. Its existing vertical-then-level detours cannot pass the stair tunnel.
The bounded diagonal fallback uses the same configured vertical/lateral probes,
full capsule sweep, media checks and transient route expiry. No ground snapping,
automatic crouch, collider reduction, new awareness or door permission is added.
The same original source reaches above the stair near
`(4.083,13.808,-11.000)` with every sampled full capsule valid.

The course supplies one labelled historical sensory clue per approach. It proves
physical route execution through original source geometry; it does not claim
that a blocked probe acquired/reacquired the actual player. The ordinary source
death course separately uses real player input and physical combat.

## 3. Enemy audio, parry and impact feedback

Resolved visual audio covers the five currently supported ordinary slice types:

| Type / mobile | Move / bark / attack | Armed defender parry | Impact 380 record |
| --- | --- | --- | --- |
| Rat / 0 | 115 / 116 / 117 | No | 0 |
| Bat / 3 | 124 / 125 / 126 | No | 0 |
| Orc / 7 | 136 / 137 / 138 | Yes | 0 |
| Skeleton / 15 | 160 / 161 / 162 | Yes | 2 |
| Thief / 138 | 243 / 244 / 245 | Yes | 0 |

EnemyBasics supplies the mappings and ParrySounds/BloodIndex flags. Parry belongs
to the **defender of an armed attack**, as traced in WeaponManager and EnemyAttack.
Natural attacks use source miss/swing; NPC misses against the player use their
source miss/swing. Positive settled physical loss selects impact and eligible
splatter; bone fragments are tagged non-blood and survive Blood Off. Skeleton
classic hurt presentation is also tagged non-blood. This adds no block mechanic,
accuracy/damage change, anatomy inference from artwork or gameplay RNG draw.

BodyFall (15) uses the actual ready corpse position and existing world-impact /
Effects routing. CORPSE emits `remains_ready` only on the live false→ready
transition after required work and cleanup delivery release. AV resolves the
locked archetype's physical model to its feedback profile. Failed preparation
has no fall, retry after success has no second fall, and native hydration emits
no ready/death cue. There is no new SAVE field, receipt or permanent dedup set.
The finite playback source releases through local_audio; retirement stops it.

Voices gates creature move/bark/attack and humanoid pain, independently of body
fall/impact Effects. Existing scope, pause, distance/muffling, budget and failure
handling apply. The visual instance retains only current target/attack cursors
and movement countdown, released with the instance. Sensing supplies a narrow
current presentation target without copying planning observations or granting
movement/attack authority. No current state is replaced by an action history.

Intentional AV choices: existing bat-style move cadence and acquisition/attack
edges apply to the other four types; DFU's random attract/attack omissions are
not copied. Thief class voice clips are enabled explicitly, whereas DFU defaults
MuteHumanSounds on. All clips/cadences/profiles, per-model feedback maps,
body-fall alternatives, parry lists and impact tags remain DATA/mod/loose inputs.
Pinned DFU mapping/code evidence is MIT (Daggerfall Workshop). Classic sounds and
textures remain external, read-only and unbundled. No original executable parity
is claimed.

Thief survivor pain reuses the existing explicit humanoid pain profile and 40%
chance, instead of introducing DFU's random cosmetic race assignment. Reference
file SHA-256 values for the nine named source files are retained in
`ph-stairs-feedback-dev/reference-sources.json`; original source and classic
asset checksums also accompany each run.

The installed/loose media-export course exposed a pre-existing P2 boundary defect:
the creature audio validator and consumer compared a provider/key Dictionary to
integer -1. GDScript rejects that comparison. Both now share a type-checked
`silent_clip` predicate, so exported audio references and explicit numeric -1
omission follow their declared interfaces. The maintained course covers real
publication and playback, not just a direct adapter validator call.

Loose overrides retain their documented initial-intake snapshot. The negative
publication check removes an installed export needed by that captured snapshot,
then restores it; it does not clear the loose cache to simulate hot adoption.
Rejected content preserves the current valid publication and constructs no actors.
Optional body-fall errors retain at most one useful latest AV diagnostic, released
on a later successful fall or retirement, rather than one record per death.

## Targeted verification ledger

Reports retain source, classic and engine identities, original positions, actual
route samples and controlled-vs-real-provider labels. Final headless and rendered
checks cover the changed behavior; the original failed runs remain available.

The source death fixture walks from the existing upper central hall down the
bookcase stairs and onto the giant staircase. Its separately labelled review
weapon uses steel accuracy +200 and damage 100 through normal captured loose
DATA, isolating a first positive physical intake. Enemy stats/health/shape/spawn,
attack contact, CHAR death, equipment/custody, preparation, player retry UI and
native capture/load stay real. The ordinary player baseline remains unchanged.
An earlier fixture's 3% stock-weapon accuracy killed the player after 28 real
misses, so it is not counted as death coverage. Earlier planning failures used
the wrong survey block or the simple corridor planner; the final fixture reuses
the maintained full-support stair planner. These are fixture limitations, not
evidence of a newly introduced player movement defect.

| Focused command | Result / owned report root |
| --- | --- |
| `verify_ph_population.ps1 -Mode headless -Focus stairs-diagnose` | 950 assertions; `ph-population-headless-72ada6647f914ed3871a0b877a465fb2` |
| `-Mode rendered -Focus stairs-diagnose` | 962 assertions; `ph-population-rendered-177d71ab17dc4005a977069e9dee5a6c` |
| `verify_ph_population.ps1 -Mode headless -Focus stairs` | 393 writer +267 independent cold-reader assertions; `ph-population-headless-f339571bd2494a2291a1523051be6dfd` |
| `-Mode rendered -Focus stairs` | 426 writer +273 independent cold-reader assertions; `ph-population-rendered-5528f5b7ea01435fa29134a97d7b0114` |
| `-Mode headless -Focus feedback-mod` | 292 assertions; `ph-population-headless-5399bb5533d445f480f6b44047302286` |
| `-Mode headless -Focus flight-doors` | 307 assertions; `ph-population-headless-dad3721e8af841869b0ac842458cc5d4` |
| `-Mode headless -Focus performance -BaselineRun .../ph-population-headless-441837f4c1d34b3cb16db7c881ce9c49` | 713 assertions and exact retained 38-resident gameplay/RNG trace; `ph-population-headless-45906c48e3724e24a30af69fe60834dc` |

The rendered source death additionally qualifies actual fragment texture/scene
appearance, Voices Off independence, body-fall pause/resume, ready retry lifetime,
forged captured-height rejection, exact restored owner state and no native
readiness/audio replay. The impact screenshot deliberately captures the injected
before-ready failure; it is not a stock placement failure. The reviewed
`native-corpse-stair-skeleton-enemy-11.png` shows the ready/restored corpse on the
original tread after retry. Engine stream submission is verified; human listening
and playtest acceptance remain separate. Existing root-certificate-store warnings
are recorded, not counted as new product failures. Passing runs have no script errors.

The single complete-composition cost comparison uses the same 32 eligible 60 Hz
ticks and 38 residents as the retained P2 baseline. Trace SHA-256 is unchanged:
`e2660e3794a9bb8247df1e913a843b9159b39412f540418ba7b9ee02213c167e`.
Mean owner update time was 3.797 ms before /4.110 ms after; presentation subtotal
was 0.424 /0.453 ms per tick. Full adapter preparation was 15.275 /15.448 s,
and 1,520 point queries took 14.997 /15.265 ms. These are individual observations,
not budgets or a statistical attribution of all timing variation to audio.
The fixture has no near scheduled actors in this interval; active flight and
stair combat have their separate behavioral evidence above. No crowd, release,
platform or broad performance campaign was opened.

The final rendered death/native, mod, flight-door, performance and headless stair
runs use the final runtime implementation. The earlier rendered stair course
predates the shared type-safe omission fix; it exercised numeric stock clips,
whose behavior is unchanged. Later rendered death and headless mod courses
independently qualify numeric and exported clips after that correction. No
broader rerun is inferred from their passing results.

Development failures are retained with their source identities: initial geometry
fixtures omitted the live source's collider exclusion or used the wrong rest-info
dictionary key; the original bat course then reproduced the real stall; later
AV fixtures had a RefCounted/Control declaration and JSON int/float comparison
mistakes. Stair death fixtures initially selected another block, used a simple
planner, lacked a controlled hit chance, or inspected native state after releasing
its capture gate. Mod fixtures initially collided with an inherited member,
mistook locked/captured definitions for a rebuild and expected an invalid
diagnostic candidate to be deleted instead of checking its actual publication
gate. These failures are not passing evidence. The exported-clip Dictionary/int
runtime failure was a real production defect and was repaired at both consumers.

## Changed files and cleanup

Runtime changes cover MOVE corpse placement, CORPSE preparation/native validation,
NPC flight/target projection, AV enemy/combat feedback, their DATA adapters and
startup composition. Baseline values live in `content/combat/m2_corpses.json`,
new `content/combat/m2_feedback.json` and new `content/npc/enemy_audio.json`.
Four maintained focused fixtures plus the population dispatch/launcher cover the
new boundaries. The five affected presentation/corpse/movement/sensing contracts
and IMP-020 execution note link this evidence. Exact paths and hashes are in
`ph-stairs-feedback-dev/git-changes.json`.

All owned launchers returned and ordinary non-elevated engine/decoder inventory
was empty. Compaction/audit covered **26 exact owned roots**, removing 245
disposable files /4,055,133 logical bytes and verifying 230 archived unique-input
members plus 322 retained evidence hashes. Two oversized failed-fixture reports
(216,091,868 original bytes) are preserved losslessly in verified gzip archives;
their original paths contain explicit archive/hash pointers. Retained run roots
contain 358 files /68,480,023 logical bytes; allocated storage was not measured.
The small development record also preserves the original screenshot/log, source
hashes and maintenance scripts. No copied project/full build/export was created.
No owned runtime user/roaming/local tree remains. Exact containment/no-reparse,
pre-deletion manifests, archive verification and activity checks guarded deletion.
Earlier P2 baselines, unrelated roots, real player storage, installed tools and
classic/reference/base data were excluded. No historical subtree sweep occurred.

Final freshness verifies all 530 final runtime/input hashes and the nine pinned
reference hashes; `git diff --check` passes. Changes remain uncommitted for GitHub
Desktop review. Compact records are `ph-stairs-feedback-dev/{owned-roots,
cleanup-verification,final-verification,git-changes}.json`.

## Human review and deferred gates

Use ordinary Explore: follow the second corridor bat up its stairs, then fight
the original skeleton on the giant staircase. Check supported remains, one body
fall and bone fragments. Armed misses against rat/bat use swing; orc/skeleton/
thief may parry. NPC misses against the player use source miss/swing. Voices Off
leaves body fall/impact Effects available; Blood Off preserves skeletal fragments.
Loading an already dead enemy should produce no new death/fall sound.

**Bounded implementation and targeted qualification are complete.**

This follow-up changes no parent, PH row or milestone acceptance. Human playtest,
missing MAGIC/disease/caster/archer providers and existing joint obligations stay
open. Comprehensive feature/project/mod/SAVE/traversal/performance/platform
matrices, release comparisons and all Windows debug/release exports are
**deferred, awaiting explicit user instruction and authorization**.
