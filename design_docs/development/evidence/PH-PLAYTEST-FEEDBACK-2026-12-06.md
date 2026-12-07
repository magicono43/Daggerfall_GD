# PH playtest feedback — 2026-12-06

User-authorized focused investigation/repairs following P1 and relevance gating.
Start: **2026-12-06 18:50:30 EST (UTC−05:00)**. Starting clean HEAD
`d73f99d23119e63df7e43207fc1bf8aad07fc4fa`; Godot 4.7.2 stable official
`ed1daf0bf`, actual installed Windows storage/media adapters and read-only
`C:/Games/Daggerfall/arena2`. Changes remain uncommitted. End:
**2026-12-06 20:02 EST**, about 72 minutes elapsed. Implemented repairs and focused
investigation are delivered; the unidentified user message remains open.
All abbreviated run roots below live under `main_project/tests/.runs/`.

## Skeletal-warrior recoverable message

The user described a resumable pause/top-left message after killing a skeleton,
possibly involving corpse/loot. **Its exact cause remains unidentified.** The
user explicitly confirmed that the separately reproduced capsule-overlap message
below was not their message. Do not count that fix as resolving this report.

The original project launch logger file was copied read-only to
`main_project/tests/.runs/ph-combat-loot-feedback-dev/player-original.log`:
155,802 bytes /1,997 lines, two INFO messages and 1,995 repeated
`Rejected stale session completion: initializing` warnings. There was no script
exception or recorded corpse/attack hold reason. A pure preferences boundary
query was using CORE's diagnostic completion matcher. It now evaluates the same
predicate without logging an ordinary false read; actual stale completions still
diagnose. Maintained boundary checks distinguish those cases.

Corpse preparation now diagnoses a transition to a changed current recovery
reason, and player/enemy attack holds log their actual message before pausing.
This adds no saved field, receipt set or message history. The original stock
source-skeleton course passed 298 headless checks before these changes
(`ph-population-headless-42f2fe7864134e9590dbc7f6ae78d219`).

Final stock source course
`ph-population-rendered-ab1728f6e59a47c59ab825a21b36641d` passed **316 rendered
checks**: real skeleton physical death, actual remains/appearance, ordinary loot
transfers/depletion and native capture. The corpse capture was visually reviewed.
Independent cold process
`ph-population-headless-89db8fe34d444ca9be7a89ff8abad0c8` passed **230 checks**:
exact current owner-state restore, no availability/activation/death replay,
post-replacement obstruction recovery and successful retry. All production inputs
still match final runtime; subsequent harness changes only add an opt-in draw
schedule to the unused combat fixture/launcher.

## Empty generated loot piles

The user-requested behavior supersedes G2's empty-inspection policy. WORLD reads
ITEM's detached O(1) count/revision summary. Initially empty sources have no
target/billboard. Emptying an open pile preserves that interaction until closure,
including ordinary deposit/retrieve before closing. Afterwards MOVE removes its
target/billboard. WORLD/ITEM retain actual source, visit, assignment and container
facts to prevent refresh/load from generating more loot. No native schema change.
Corpses/player drops retain their own existing lifetime rules.

Rendered writer and independent cold reader
`dungeon-treasure-rendered-7bb5ac26e7b84ceda109e557818ff69d` passed **191/45**
checks without script faults. They cover source visibility, stock transfers,
deposit/retrieve, closure, no reroll and saved depleted contents/visibility.
The rendered empty-remote capture was reviewed; target-removal assertions occur
after closing it. Prior attempts `7b66dba5a0cf46d0b30e9fed14e0d3e6` and
`c1e59184bc924f0ea6d550cca2c205cc` are failures despite green result assertions:
the old G2 fixture read released NPC operations and assumed rat inventories exist.
The fixture now checks current residents/optional possessions, preserving the
state-lifetime policy instead of retaining completed work.
Final independent headless reader
`dungeon-treasure-headless-ad1ff2683c94429f898c4a4caeb09389` passed **43 checks**
on current sources, including exact owner state and empty-target visibility after
load. The known Windows root-certificate-store startup warning is unrelated to
the in-game report; no final run contained a script exception.

## Running fight and same-frame occupancy

New maintained 60 Hz course uses ordinary running, mouse-look and attack inputs,
32 resident source enemies, two scheduled enemies, actual player/enemy physical
resolution and 256 fixed ticks. It is distinct from the old active-pursuit
benchmark, which did not exchange sustained attacks. Fixture setup bugs and
failed original attempts are retained; only validated matching runs are compared.

One valid running course reproduced a separate production defect at tick 136:
`Initial capsule overlap requires placement recovery.` (`ph-population-headless-25dd7f6b4d3845c98606845d722e9c4c`).
NPC/player current transforms had advanced ahead of Godot's collision snapshot.
An empirical probe confirmed that same-frame force-update/body-state calls did
not refresh that snapshot. MOVE now checks swept current player/NPC capsules in
both directions before committing ground fragments. Blocked movement remains
normal occupancy. No gameplay speeds, AI frequencies, reach, damage or RNG changed.
This qualifies the exercised ground joint, not all air/platform/shape boundaries.

## Combat update measurements

CPU durations below cover the whole measured session-host update for the scene,
not each NPC. They exclude fixture tracing and the independent AV rendered
callback; they are not total frame time. All timing runs execute without competing
engine jobs. Exact full traces compare sensing, pursuit, movement, COMBAT, all
poses/vitals and RNG across 256 normal ticks.

The repair avoids redundant read-only work: NPC roster validation no longer
constructs discarded sensory dictionaries; AV obtains visual bindings in one
pass and MOVE resolves each equal LOC space once per batch call. No pose survives
the invocation. Player contact acquisition opts the actual capsule composition
into conservative distance rejection before full collider projection; custom
providers keep their original roster request. Enemy melee rejects an empty
eligible-point set before gathering blockers and bounds distant blocker poses.
Existing eligibility, witnesses, ordering, obstruction and callback checks remain.

| Headless running fight | Before | After |
| --- | ---: | ---: |
| Whole-host mean | 12.763 ms | 11.253 ms |
| Host 95th percentile (nearest rank) | 14.738 ms | 12.579 ms |
| Highest host sample | 27.849 ms | 23.741 ms |
| Player contact phase peak | 14.329 ms | 11.992 ms |
| Settled presentation mean | 1.893 ms | 1.159 ms |

Baseline `ph-population-headless-f73cc6a584254a038dd938c39194c941` and final
`ph-population-headless-f83704048b1c4051970a0cc17c25be8f` each passed 628
checks; complete gameplay trace hashes are equal. Preliminary optimized `aab7978a844b4d979726d00c34928a63`
also passed, but the final run includes explicit production-only capsule opt-in
and compatibility coverage. Intermediate `2308f9cd40c94c769ca2883e9ca81307`
also matched (mean 11.471 /peak 20.584 ms). The final source run above follows
the defeated-visual fallback correction and experimental-driver retirement.
Baseline includes the functional occupancy fix;
these numbers isolate the subsequent read/query optimizations.

The original-schedule rendered comparison `9f2923612e3d4125862dbd51f22b74a9`
→ `ab05557675734df48f0bd500d15c546a` passed 644 checks each with exact full trace
equality: host mean **13.160 →11.653 ms**, p95 **15.342 →13.277 ms**, peak
**26.515 →23.150 ms**. It predates only the unchanged-live-path defeated-visual
fallback, diagnostic ordering and test routing/pacing follow-ups. Final current
headless and paced rendered checks qualify those changes separately; this older
pair is reused only for its matching original schedule/read-query comparison.

## Enemy rendering

The separately requested rendering comparison retains AI, bodies and state while
hiding enemy sprites. Before query optimizations, visible/hidden rendered courses
`9f2923612e3d4125862dbd51f22b74a9` / `ccd6059ec90e47819ef503f3332e6ddc`
passed 644 checks each with equal full gameplay traces. Host means were
13.160/13.046 ms. That small CPU difference alone is not a GPU measurement.
Sampled enemy AV callbacks cost about 2.3–2.4 ms, motivating their read batching.
Final visible/hidden runs additionally collect actual frame-post-draw intervals.
These intervals include the fixture's detailed trace generation and cannot be
advertised as production FPS. No raw GPU timestamp API was exposed by this build.

The first collector ran with the original CPU fixture's physics catch-up batching
(`ab05557675734df48f0bd500d15c546a` / `b7c259277b1c4c3db92426c04dc8c9af`),
so its roughly 32 draw intervals over 256 ticks do not isolate drawing cost.
`-RenderPaced` now supplies one measured update per draw as a separately identified
schedule. Attempt `88484970307545ca9a5f20290e0f1e0a` passed its 644 functional
assertions but correctly **failed** comparison against the different unpaced input
schedule (first difference: player position at tick 3). It is not CPU before/after
evidence. The final drawing pair uses a fresh matched paced baseline and requires
exact full trace equality within that schedule.

Final paced pair `ph-population-rendered-37be42b8aad24b3884b8280854f2e4d3`
/ `ph-population-rendered-954c4d2812a84cacaee881465bc10909` each passed **644
checks**, with equal complete gameplay traces. Visible/hidden mean frame-post-draw
intervals were **28.000 /28.264 ms** (255 samples each; p95 **33.187 /33.521 ms**).
Host means were 12.820 /12.938 ms. Hiding sprites produced no demonstrated benefit
in this specific encounter, so there is no evidence here that their drawing is
the main slowdown. These trace-heavy fixture intervals are explicitly not a
production FPS/GPU benchmark or a promise about larger/more visible populations.
The remaining CPU contact spikes warrant attention before claiming consistently
smooth 60 FPS. The repaired visual query path's sampled callbacks cost about
1.57 ms in the original schedule versus 2.38 ms before; the paced pair sampled
about 1.77–1.85 ms. Callback means are samples of the latest callback per tick,
not an independently weighted profile of all rendered frames.

## Focused boundary checks and remaining gates

`tests/ph_feedback_boundary_cases.gd`: **57 clean checks**, covering quiet CORE
reads versus diagnosed stale completion, detached ITEM summaries, physical
snapshot lag/current swept capsules, point/batch pose equality/freshness, invalid
scope/tickets/inputs, candidate bounds, custom contact adapter compatibility and
retention of an existing defeated visual until the corpse association is current.
Log: `ph-combat-loot-feedback-dev/boundaries-final.log` (earlier 55-check report
retained separately). Review corrected the new AV batch's absent-binding fallback
so a living-only roster cannot prematurely remove that existing visual.

Experimental rendered running-skeleton attempts
`ph-population-rendered-3b3e509e2195457fb000b2c6c90a8c09` failed its required
kill assertion after ordinary player death (health zero); there was no attack,
ground or corpse recovery reason. Retry
`ph-population-rendered-21a4d47249434c32a130793ff03bd147` used finer 25 ms
running steps and again ended in ordinary player death (31 player physical
resolutions, no positive hit against the unchanged skeleton). Both performed
hundreds of actual running steps without technical recovery; neither establishes
successful death/custody continuation. The experimental driver is retained under
the dev artifact root, rather than installed as a maintained test requiring a
victory from that altered input sequence. Final death/custody qualification uses
the existing stock source course; the maintained 60 Hz course independently
qualifies running with two scheduled enemies. No health/stat/hit-policy change
was made to obtain a passing result.

The host still has occasional expensive contact ticks; the improvement does not
establish a locked 60 FPS guarantee. Sensing, movement and finite contact witnesses
remain real costs. Human replay of the original unidentified skeletal message
remains necessary if it recurs. Comprehensive feature/project qualification,
broad stress/platform/corpus matrices and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**. No parent,
PH row, milestone or human acceptance gate is closed by this work.

## Evidence freshness and cleanup

Final audit verifies six current integration reports, **716 current source/input
hashes**, **58 read-only classic hashes**, 57 focused boundary checks and retained
trace equality. All production inputs in the final source-skeleton writer/reader
match current runtime; their four explicitly recorded differences are later
combat-fixture/launcher draw-pacing changes only. No content, native library,
toolchain, SAVE schema, AI cadence, attack frequency or gameplay value was changed.
HEAD remains the starting commit and no branch/commit/export operation occurred.
`git diff --check` passes. Audit receipt:
`ph-combat-loot-feedback-dev/final-verification.json`; measurements:
`ph-combat-loot-feedback-dev/measurements.json`.

After owned launchers returned and the ordinary engine/decoder inventory was
empty, 28 exact task roots were compacted/verified. Removed **306 disposable files
/22,999,144 logical bytes**; verified **206 recovery archive members** and **466
retained evidence files**. Original failures, fixtures, unique native/override
inputs, logs and reviewed captures remain. Absolute containment/no-reparse checks,
archive/member hashes and repeated activity checks guard native PowerShell cleanup.
No copied full project/build/export was created or retained; external classic,
reference/base data, ordinary player storage and unrelated run roots were untouched.
The owned roots retain 229,566,335 logical bytes of evidence. Transparent NTFS
compression of 45 large JSON files preserves their paths/hashes/bytes and reduces
that subset's measured allocation from 150,654,976 to 50,081,792 bytes; no whole-tree
allocated/free-space claim is made. See dev-root `cleanup-verification.json` and
`evidence-compression.json`. Cleanup starts no deferred verification gate.
