# DFU dungeon enemy activation versus the current P1 update policy

Research started **2026-12-06 16:34:26 EST**. Scope: the user's request to trace
DFU's costly enemy thinking, compare our implementation and recommend an approach
before further optimization. This is source/snapshot research, not implementation
or adoption of a new gameplay policy. Runtime code/content remains unchanged.

Completed **2026-12-06 16:48:18 EST** (approximately **14 minutes elapsed**).
The source/snapshot comparison and recommendation are complete. The initial
30–50 minute estimate shortened through reuse of the existing guarded P1 evidence.

Primary evidence is the read-only pinned tree
`reference_material/daggerfall-unity-1.1.1-cve-2025`. DFU source is MIT; original
classic game data retains its external-data terms. The published
[v1.1.1 EnemySenses source](https://github.com/Interkarma/daggerfall-unity/blob/v1.1.1/Assets/Scripts/Game/EnemySenses.cs)
also corroborates the proximity-or-sight target-acquisition gate. Local file lines
and hashes below refer to the pinned tree, without assuming byte identity with
the public tag or original-executable parity.

The [bounded inventory](PH-NPC-ACTIVATION-DFU-COMPARISON-2026-12-06.inventory.json)
contains all 15 inspected source/settings/license hashes, exact snapshot input
hashes, converted distance bands, per-actor opening calculations and verification
that all 460 runtime inputs still match the last focused run. The reproducible
reader is `main_project/tests/.runs/ph-npc-activation-research-20261206/analyze.py`.
No engine, Unity build, classic import, corpus sweep, performance suite or export
was started for this research.

## Finding

The user's recollection is broadly right about limiting costly acquisition to
relevant enemies. DFU does **not** implement a simple camera/render-distance switch
that completely disables every distant enemy. It keeps authored dungeon enemies
instantiated, restricts full target acquisition using proximity **or** visibility,
and skips pursuit decisions when there is no useful target. Distance checking,
some line-of-sight probing, timers, physical obligations and other component work
can continue. Existing pursuit is not abruptly stopped at the proximity boundary.

Our residency matches that general idea; our steady-state AI scheduling is more
eager. All 32 registered living residents enter the sensing, combat and movement
loops, including enemies without accepted contact or a useful destination.

## DFU call path and actual gates

Paths in this section are below the pinned tree's `Assets/Scripts/`.

1. **Instantiate and retain:** `Utility/RDBLayout.cs:1501–1566` creates each selected
   enemy prefab, configures its type/reaction/gender and source distance index,
   grounds non-flyers, assigns its LoadID and emits the spawn event. The marker's
   `SoundIndex` supplies `ClassicSpawnDistanceType` through `SetupDemoEnemy` and
   `MobileUnit`. `Internal/DaggerfallEnemy.cs:44–50` registers the object.
2. **Classify proximity:** `Game/EnemySenses.cs:225–309` converts the source index
   to entry/retention distance bands and updates `WouldBeSpawnedInClassic` on
   classic ticks. This flag is AI/rest eligibility metadata in this path. Crossing
   its boundary does not instantiate, destroy or reroll the actor.
3. **Allow distant sight:** `EnemySenses.cs:373–409` still tests whether an enemy
   outside that band can see the player. At periodic reassessment, `GetTargets()`
   runs only when the observer is inside the band **or** sees the player. With no
   target, the method returns before the main detection/prediction work.
4. **Observe an existing target:** lines 417–537 continue sight/detection for a
   retained target. Hearing runs only after detection and while sight is lost.
   `StealthCheck()` at lines 618–655 rejects observers outside the classic band
   and targets beyond 25.6 metres. `GetTargets()` at lines 751–873 also rejects an
   NPC candidate outside its own band unless visible, after relationship/team/
   quest filtering. Alternate sense delegates remain separate extension points.
5. **Move when useful:** `Game/EnemyMotor.cs:155–180` is still a FixedUpdate
   component. Paralysis, knockback, gravity and timers are handled; `HandleNoAction()`
   at lines 357–366 prevents `TakeActionHandler()` when there is no target, no
   usable predicted position or no pursuit time. Already acquired pursuit can
   continue outside the entry band until its normal conditions end.
6. **Attack locally:** `Game/EnemyAttack.cs:51–86` still updates cooldown and speed
   and can consume a classic opportunity roll while idle. `MeleeAnimation()` at
   lines 153–182 requires sight, facing and reach before starting an attack.
   Thus even DFU's distant enemy cost is not literally zero.

`ActiveGameObjectDatabase.cs:30–68,205–239` caches registered objects and filters
Unity `activeInHierarchy`/enabled components. Its word “active” does not mean
“within the player's AI radius.” `GameManager.DisableAI` is a global switch in
these component paths. `DaggerfallMobileUnit.Update()` and `EnemySounds.FixedUpdate()`
also perform their own presentation/audio work; audio uses its own attract radius.
No camera visibility toggle was found in the traced stock enemy component path.

### Distance is more specific than a render radius

These are **horizontal radii with vertical bounds**, with a separate outer
distance check—not per-block visibility or navigation connectivity. All values
below are metres, using source `MeshReader.GlobalScale = 0.025`:

| Source index | Enter: horizontal radius | Enter: enemy Y minus player Y | Retain: horizontal radius | Retain: vertical |
| --- | ---: | --- | ---: | --- |
| 0 | 25.6 | ±3.2 | 25.6 | ±9.6 |
| 1 | 9.6 | ±3.2 | 25.6 | ±9.6 |
| 2 | 16.0 | ±3.2 | 25.6 | ±9.6 |
| 3 | 19.2 | ±9.6 | 25.6 | ±9.6 |
| 4 | 19.2 | ±19.2 | 19.2 | ±19.2 |
| 5 | 19.2 | −19.2 to +3.2 | 19.2 | ±19.2 |
| 6 | 19.2 | ±6.4 | 19.2 | ±19.2 |

The inspected path first requires its stored 3D player distance to be below
`1094 × .025 = 27.35 m`. Entry versus retention supplies hysteresis, especially
for indices 1/2. The calculations use the previous stored distance before updating
it later in FixedUpdate; initialization and one-tick transitions are further
reasons not to treat a snapshot calculation as an observed Unity result.

The prior P1 trace's word “rectangles” is corrected to radius/vertical bands.
This clarifies source geometry; the current project still retains these indices
as metadata rather than applying them as AI scheduling gates.

### Acquisition cadence is separate from the physics tick

`GameManager.cs:42,490–507` nominally raises a classic tick every 0.0625 seconds,
resetting rather than retaining timer remainder. `EnemySenses.cs:314,388–409`
increments the target-reassessment timer only on those ticks by
`Time.deltaTime / .0549254`, then resets it when greater than five.

At the pinned serialized **0.02-second** Fixed Timestep, straightforward source
calculation gives classic flags every four physics steps (0.08 seconds), and
target reassessment every fourteen such flags (about **1.12 seconds**). This is
source-derived default timing, not a measured Unity runtime cadence or a claim
that all AI runs at 1 Hz. Sight checks and motor processing still run more often.
We should retain our explicit owner clocks rather than copying this accumulated
timer/quantization behavior accidentally.

## Comparison with the current Godot implementation

| Work | DFU traced dungeon path | Current P1 path |
| --- | --- | --- |
| Population existence | Selected authored enemies are instantiated and retained | All 32 assigned supported enemies retain stable CHAR/ITEM/NPC/MOVE identities and bodies |
| Full target acquisition | Periodic, gated by classic proximity or visible player | Every resident enters sensing; current candidate is evaluated each eligible update. The 62.5 ms reassessment setting mainly limits switching among alternatives |
| Far unseen enemy | Distance/cone/sight probe; usually no acquired target; early return | Relationship, actor/pose/geometry and provider-context work can run before recording no sensory opportunity |
| Movement without contact | Local target/memory/timer checks suppress tactical action | Actor, sensing projection, vitals, progression, profile, body pose and movement context are read before `pursuit_stopped` |
| Combat without intent | Local timer/speed checks and possible opportunity draw; no attack outside contact conditions | Every resident receives profile, actor/restriction and cadence checks before discovering no intent; actual RULE draws occur after contact admission |
| Extension/state boundaries | C# components, local fields, delegates and cached object registry | Scoped owner requests/projections, current clocks/RNG, explicit mod definitions, retry/recovery and native links |

Current references: `scripts/session/session_shell.gd:219–310`,
`scripts/npc/enemy_construction.gd:485–497`, `scripts/npc/sensing.gd:333–416`,
`scripts/npc/movement.gd:296–355`, and `scripts/combat/enemy_attacks.gd:220–307`.
The [focused cost repair](PH-07-P1-NPC-UPDATE-COST-2026-12-06.md) already reduced
redundant projections and irrelevant rays. It preserved this all-resident schedule.

### What the retained Privateer's Hold evidence shows

The current baseline has **15 central fixed enemies and 17 random enemies in the
four border blocks** (3/5/5/4 by border placement). The opening trace contains:

- 32 selected player targets, but **zero accepted prior contacts**;
- 32 `no-geometric-opportunity` tracks;
- 32 `pursuit_stopped` movement results and zero active attacks.

That scene nevertheless consumed **37.6 ms** per measured whole update, with
about **33.4 ms** in sensing, NPC movement and enemy COMBAT. Those are historical
focused measurements, not a new benchmark or a DFU-versus-Godot engine comparison.

Applying the DFU entry bands to the retained Godot MOVE poses gives **0/32 inside**
at both the opening and the initial upper-hall review landing. The result is also
zero after adjusting centres to sole-relative Y deltas. These are illustrative
counterfactual calculations using our bodies/poses, not reconstructed DFU actor
transforms or an exact statement of DFU's running flags. At the opening, **24**
remain inside our 102.4 m /180-degree sight broadphase before obstruction, so the
far-sight exception still needs work even when the proximity set is empty.

The user-approved [PH-01 source policy](PH-01-HANDOFF-2026-12-03.md) explicitly
preserves deliberate disconnected regions. The 17 border enemies substantiate
the scaling concern, but “border block” does not prove every room/enemy in that
block is unreachable. This research does not certify a reachable-enemy count.
DFU's inspected AI gate performs no global path-connectivity test.

## Recommended approach

**Use DFU-inspired relevance gating with our persistent owner model.** Separate
residency from the set scheduled for expensive AI. This is the more useful next
step than continuing to shave the same full checks for all 32 idle enemies.

| Situation | Recommended work |
| --- | --- |
| Distant, unengaged, no required owner work | Cheap current position/range/cone checks and bounded wake/visibility probes; preserve actor facts and collision representation |
| Nearby or potentially visible, or explicit supported sensor/owner wake | Evaluate current relationships and real perception at the chosen profile cadence; enter the active set only on valid conditions |
| Accepted contact, useful pursuit, retaliation, committed attack, impulse or unfinished delivery | Continue the required owner updates regardless of crossing the ordinary entry boundary; end through normal expiry/settlement |

Wake eligibility should be shared by sensing/movement/combat rather than each
owner rebuilding the whole roster and repeating broadphase work. Keep it with
NPC scheduling; MOVE supplies current physical poses, LOC supplies geometry and
qualified connectivity, WORLD supplies residency, DATA supplies published policy,
and CORE supplies eligible time/scope. Use narrow current projections/indexes and
invalidate them on the actual owner changes/callback boundaries.

Use the retained source distance indices as an explicit, replaceable baseline
input if that policy is selected, with hysteresis and a long-range sight exception.
Wake checks must cover effective published sight/hearing/alternate-sensor ranges,
retaliation, eligible allies and explicit quest/mod obligations. A graphics draw
distance or the player's camera frustum must not control gameplay: an enemy behind
the player can still attack, and a distant visible enemy must be able to acquire.

Connectivity can provide a further conservative filter only when LOC has proved
it for the current topology and the relevant sense/action. It must account for
doors, secrets, teleports and modded content. Keep unknown regions eligible for
ordinary probing; permanently deleting border enemies or performing global path
searches every frame would not solve this boundary appropriately.

This proposal changes scheduling/acquisition policy. It is not established as a
behavior-identical continuation of the prior micro-optimization. The approved
180-degree sight policy, opportunity-gated concealment, 62.5 ms nominal illusion
windows, 12.5-second pursuit, contact precision and owner clocks remain constraints.
Wake latency, exact proximity/retention defaults and target-selection cadence
should be made explicit before implementing them. The source-derived DFU timer
quirk should not silently become a new project cadence.

### Lifetime and SAVE requirements for any later implementation

| State / owner | Purpose and consumers | Release or reconstruction |
| --- | --- | --- |
| Current resident/source assignment; WORLD/NPC | Stable actor, type, visit, defeat and custody; CHAR/ITEM/MOVE/AV/SAVE | Existing visit/actor disposition; sleeping does not reconstruct, reroll or respawn |
| Current relevance membership and next probe deadline; NPC | Schedule only eligible sensing/movement/combat work | Remove on actor/scope retirement; rebuild from current state on native load, without activation/loot events |
| Actual observations, prior encounter, pursuit, cooldown/phase, effects, impulses and unfinished obligations; their existing owners | Gameplay continuation and required consumers | Existing expiry/settlement rules; distance alone cannot discard them or freeze required work |

Current native formats represent idle/settled owners and validate actual stored
actor associations; they do not justify manufacturing one brain record for every
resident. Existing population fixtures do assert all-resident profiles/cadence
after ticks, so those expectations would need to distinguish residency from
scheduled thinking. Preserve real native links and SAVE boundaries, including
full-height NPC settlement before capture. Do not skip expired-memory arithmetic
when validating/restoring a live sensing track, replay missed thinking/RNG draws,
build sleep/wake histories, or use new activation events to mean resumed thinking.

## Recommendation limits and next evidence

The recommendation is a hybrid, not a port of DFU's full component lifecycle.
Our identity, mod publication, observation precision and persistence boundaries
remain useful. DFU's nearby/visible acquisition and cheap idle exits supply the
missing scheduling lesson. We should also preserve efficient behavior when many
enemies really are engaged; sleeping irrelevant enemies cannot establish that
worst-case cost is satisfactory.

A later bounded implementation should check wake/retention boundaries, far sight
and rear attacks, current pursuit/commitment/retry obligations, modded sensors and
native continuation, then measure idle versus engaged updates at the normal game
timestep. This research predicts no millisecond saving and performs none of those
runtime checks. Direct Unity profiling and exact per-source reachability remain
unmeasured. Comprehensive verification, broad stress/performance/platform matrices
and Windows exports remain **deferred, awaiting explicit user instruction and
authorization** for their scope. No new gameplay decision or implementation was
recorded as approved here.


## Authorized implementation follow-up

The user subsequently authorized the recommended relevance gating. See the
[implementation contract](../NPC_RELEVANCE_CONTRACT.md) and
[focused checks, measurements and remaining gates](PH-NPC-RELEVANCE-2026-12-06.md).
The research above records the pre-implementation comparison; it is not itself
a performance or implementation qualification.
