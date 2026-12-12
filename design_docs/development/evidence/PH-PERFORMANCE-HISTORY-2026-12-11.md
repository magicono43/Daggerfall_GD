# PH performance history — 2026-12-11

**Later call-level attribution:** The [next focused pass](PH-PERFORMANCE-ATTRIBUTION-2026-12-11.md)
compares hot functions with this baseline and measures the extra nearby idle AI
chain separately while retaining the current bodies/sprites. Its ranking refines
the history leads below; it does not replace these original measurements.

Started **6:02:28 PM EST (UTC−05:00)** on clean HEAD `cab0261` (Work81).
Completed **6:48:27 PM EST**, approximately 46.0 minutes elapsed.
Initial estimate 45–90 minutes. This continues the
[authorized PH polish assignment](../handoffs/PH-POLISH-INVISIBILITY-PERFORMANCE-PROMPT.md).
The user requested locating the final movement/AI optimizations and investigating
subsequent additions. Git history was read without changing branches or commits;
historical execution used disposable isolated snapshots. Changes remain for review.
No comprehensive checkpoint or export was authorized or executed.

## Last optimized baseline

The user's recollection of five enemies near 60 FPS is supported by both the
original reports and fresh execution. The previous pass's pre-MAGIC comparison
used `3cefc18`, already after the first measured loss. Its 40.74 FPS observation
remains valid; the selected baseline was too late to locate the near 60 period.

All times below are December 7, 2026, EST. They identify recorded Git commits,
rather than the earlier implementation completion times in their reports.

| Commit /Work | Time | Relevant change |
| --- | --- | --- |
| `72edb68` /34 |11:09:55 AM |Native NPC engine motor; physical movement separated from timed decisions. [Evidence](PH-ENGINE-PURSUIT-2026-12-07.md) |
| `a927bf4` /35 |12:06:32 PM |Shared crowd perception/actor preparation and current capsule spatial index. [Evidence](PH-CROWD-SHARED-READS-2026-12-07.md) |
| `4e62e6b` /37 |1:49:14 PM |Per-body pose invalidation and reduced unchanged presentation submissions. [Evidence](PH-RESIDENT-PRESENTATION-2026-12-07.md) |
| `72f937f` /38 |4:04:32 PM |Consolidated movement admission, exact float32 height comparison and opaque world shader specialization. Original five-rat results:59.99/60.00 FPS. [Evidence](PH-MOVEMENT-WORLD-RENDER-2026-12-07.md) |
| `37f1d25` /39 |6:14:20 PM |Required stair/contact recovery correction and native motion scratch reuse. [Evidence](PH-STAIR-CROWD-2026-12-07.md) |
| `007ddd8` /40 |7:17:54 PM |Operation-local owner preparation. [Evidence](PH-OWNER-PREPARATION-2026-12-07.md) |
| **`74c8c48` /41** |**7:48:21 PM** |Last player context/posture/climb preparation pass. **Fresh five-rat result:59.96 FPS.** [Original evidence](PH-PLAYER-PREPARATION-2026-12-07.md) |

The ground `npc_kinematic_motor.gd` algorithm remains unchanged from `74c8c48` to
current HEAD; its later small change certifies an air endpoint. Native adapter
sources match exactly. Shared preparation, individual pose versions, native height
comparison and the capsule index remain present. Sensing definitions are unchanged
across this interval. The earlier optimizations have not been wholesale removed.

## Subsequent additions and cost boundaries

| Commit /date EST | Addition | Relevance |
| --- | --- | --- |
| **`f377310` /Dec7 10:09 PM, Work42** |Six original flying bats enabled; air routing, occupancy and bat audio |First confirmed material loss:the next recorded commit after `74c8c48`. Resident count 32→38; five-rat course schedules 6–7 rather than 5 actors. |
| `3cefc18` /Dec7 11:54 PM, Work43 |Flight detour/corpse corrections; wider creature feedback/voices |Previous 40.74 FPS comparator already uses the slower flying-era composition. |
| `b5ae973` /Dec8 1:01 AM |Creature audio scheduler and door approach work |Additional current audio/awareness reads, including resident sprites without pursuit. |
| `3949387`, `45e5b89`, `676f2aa`, `c508cc5` /Dec8–9 |Spell library, casting, health delivery and spell presentation |New owner/presentation paths; actual cast/projectile work is conditional. Timing alone does not establish a frame penalty. |
| **`cbc31e0` /Dec9 2:53 PM, Work60** |NPC casting/tactical coordinator; three Imps enabled |Resident count 38→41 and new tactical work. Current rats/bats have no casting policy and skip spell selection. |
| `4ddcbd1` onward /Dec9 |Timed, periodic and defensive effects |Additional current-state consumers. Prior function profiles show empty statuses alone do not explain the entire dense-group loss. |
| **`17a8738` /Dec10 8:20 AM, Work70** |Counter/utility/concealment plus traversal |Ordinary player movement gains traversal checks even without active traversal spells. Introduced unconditional NPC alpha submission repaired below. |
| `443584f`, `c3e0df7` /Dec10 |Attribute/condition and object utility effects |Additional owner composition; no independent per-commit FPS attribution established here. |
| **`521a54b` /Dec10 5:26 PM, Work74** |Physical archery and original Archer enabled |Resident count 41→42; additional nearby scheduled actor in the rat-room course. |
| **`10f16f4` /Dec10 9:49 PM, Work75** |Real source mechanism/throne lift |Mechanism/geometry work in ordinary composition. Previous repair removed unnecessary idle packets. |
| **`54becaa` /Dec11 12:23 AM, Work77** |Dungeon automap |Exploration survey continues with map closed. Earlier repairs reduce graph/ray preparation; surveying still costs time. |
| `578eee8` through `cab0261` /Dec11 |Concealment, map, query, GPU and active-enemy repairs |Remove repeated preparation while retaining delivered features; their measurements remain separate evidence. |

This is a source/history attribution map, not a benchmark of every intervening
commit. No exact FPS penalty is assigned to MAGIC, archery or automap from dates.

## Fresh historical isolation

Godot 4.7.2 `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, 1152×648,
VSync 1, 60 Hz physics, production `Engine.max_fps=0`. One demanding engine job ran
at a time. The same maintained authored running course measures 20 seconds after
warmup, with five pursuing rats and about 70.9 m travel. Function profiling is off.
CPU and GPU overlap; their timings must not be added.

| Runtime and composition | FPS |Mean physics |Mean world GPU |Scheduled actors |
| --- | ---: | ---: | ---: | --- |
| `74c8c48`, original 32 +3 course rats |59.96 |11.789 ms |9.546 ms |5 |
| `f377310`, original 38 +3 course rats |39.73 |13.499 ms |12.262 ms |6–7 |
| `f377310`, diagnostic earlier 32 +3 course rats |50.54 |12.594 ms |9.933 ms |5 |

The population control restores six bat declarations to their prior explicitly
excluded state in the disposable fixture. It retains the newer runtime, ground
actors, geometry, stats and movement parameters. It is an attribution experiment,
**not a shipping repair or proposal to remove bats**. It recovers a substantial
part of the loss but not the whole60-FPS result. Remaining differences include
shared/runtime paths and measurement variation; this does not identify a single
flight function as the whole remaining cause.

Sense/MOVE/melee/presentation means rise from 3.117/3.332/1.351/0.560 ms at
`74c8c48` to 3.703/3.666/1.638/0.997 ms at `f377310`. The population control yields
3.292/3.556/1.424/0.606 ms. Additional physics work and rendering both changed.
Near the 60-Hz tick limit, extra physics catch-up steps can sharply reduce draw
frequency; a modest per-tick increase need not produce a modest FPS change.

The current 45-resident course schedules 7–8 actors. Five pursuing rats are
supplemented by nearby bat/Archer work; another bat enters on a lower cadence.
Blocked awareness through a floor does not imply an actor is outside relevance
bands or free to update. Prior real wall/floor probes blocked acquisition; there
is no basis here to claim sensing through terrain. The previous actual first-Imp
and two-rat observations retain their
[recorded identities and limits](PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

### Snapshot integrity and setup failures

Native source equality was checked before reusing installed DLLs. Six content
files needed exact pinned CRLF reconstruction from the prior verified recovery
archive; each matched its unchanged validator's expected SHA256. No pins were
relaxed. Historical-only execution changes cover launcher identity, setup/control
switches, expected resident counts and scheduled-ID observations. The population
control also changes those six source selections and its gallery expectation.

The first `74c8c48` setup lacked the editor class cache and stopped before gameplay;
required resource preparation and setup smoke then passed. An unwired control
setup was also stopped before gameplay. The first actual control course failed
its inapplicable “bat preview exists” assertion; its data remain diagnostic,
not a passing course. Corrected control setup passed before the measured rerun.

## Concealment presentation repair

`17a8738` added a native `Sprite3D.modulate.a` assignment to every resident on every
draw, outside the earlier image/direction guards. Ordinary actors resubmitted
unchanged opacity with no concealment active:45 color writes per draw in the
current five-rat fixture.

AV now reads current concealment/native color each draw, preserves current RGB,
and submits color only when its actual `Color` value changes. Setting alpha on a
`Color` before comparing respects native float32 precision; comparing native 0.3
against a double literal would repeat the older height precision mistake. Native
visibility also changes only when required. No effect cache, delayed removal,
NPC exclusion, gameplay clock or SAVE schema change was introduced.

The opt-in `modulation_updates` diagnostic describes only the latest render,
resets each measured render and releases with the visual scope. Its consumer is
the focused fixture's existing `process_costs` observation. No history, persisted
field or gameplay authority is added. Existing pose/binding cache lifetimes remain.

The new maintained `enemy_concealment_presentation_cases.gd` uses the production
render method with actual native nodes/camera and controlled current sources.
Before repair, 3/17 assertions fail on repeated ordinary/Chameleon submissions.
Independent headless and rendered checks pass 17/17 after repair. They also check
immediate hide/reveal, coexisting effects, opacity restoration, RGB preservation,
unavailable poses and presentation enable/disable. Existing visual revision checks
pass 17/17.

The matched instrumented current courses both pass 82 assertions. Color writes
fall 45→0 per draw; mean AV render callback falls 1.166→1.091 ms. Observed FPS is
10.25→17.80 and physics 15.906→14.827 ms, with unchanged 7–8 scheduled actors.
Those whole-scene improvements cannot all be assigned to the color guard: other
CPU phases also vary, and the prior unmodified current run measured 20.29 FPS.
The reliable direct result is eliminating redundant native color submissions;
this small repair does **not** restore dense-group 60 FPS or establish a stable
whole-scene speedup. GPU time is 12.620→12.467 ms, not evidence of a major GPU fix.

## Coverage and retention

Development root: `main_project/tests/.runs/ph-history-regression-dev/`. Commit
timeline, source identities, summaries and original failure logs are retained.
Historical roots below relocate to `historical-evidence/<commit>/<root>` before
snapshots are removed. Prior evidence read for comparison remains protected.

| Check | Exact historical root, or development label |Result |
| --- | --- | --- |
| `74c8c48` setup |`ph-population-headless-e325a1f212774202be86d1cb01e10fef` |52 passed |
| `74c8c48` five rats |`ph-population-rendered-d1f54c5c986d4a13ba20c831c82c3399` |77 passed |
| `f377310` setup |`ph-population-headless-ab872d56fb2c4d049b1a6d3fb45778bb` |52 passed |
| `f377310` five rats |`ph-population-rendered-d26d49fa851e4da299486143803a00cf` |80 passed |
| Earlier-population control setup |`ph-population-headless-2a4795383c454ce59cca6435244f022c`, `ph-population-rendered-4dd62dc31e014eb6a105f6092f50deb3` |53/71 passed |
| Earlier-population control course |`ph-population-rendered-fa9936b41b9a4f45a66e2d26cb8321ca` |80 passed |
| Original color reproducer |`alpha-before-headless` |Expected 3 failures, preserved |
| Color repair |`alpha-after-headless`, `alpha-after-rendered` |17/17 each |
| Existing cache boundary |`existing-visual-revision-headless` |17 passed |

Current before/after roots under `tests/.runs/` are respectively
`ph-population-rendered-af13e729730540419c3b02f63cb01d45` and
`ph-population-rendered-dc90d1d05d7e4d7e8512a3b342e48568`.
Historical command: `tools/verify_ph_population.ps1 -Mode rendered -Focus
frames-crowd -CrowdCount 5 -ProductionFramePacing`; control adds retained
historical-only `-HistoryGroundControl`. Current courses also add `-AIDetails`.
Small checks run the maintained script with isolated APPDATA, independently using
headless or ordinary rendering. Development `check.ps1` records exit status and
script identities. Failed/interrupted reports are retained as such.

The native SAVE format, source application/removal and reconstruction were not
changed by this repair. Earlier actual first-Imp/native observations retain their
original generations and source identities; they are not described as executions
of the new AV guard. Fresh native-node checks cover the changed render boundary.

All owned launchers and engine children exited. Cleanup removed both full copied
projects and their reproducible Git archives, preserved 170 historical evidence
files, and archived unique inputs before deleting runtime/cache payloads. An
independent check verified six newly created input archives /45 members and exact
before/after AV source hashes against their measured identities. The 12 exact run
roots plus this development root retain about 92.8 MB logical before final small
records; global and allocated storage were not measured. See
`{cleanup-plan,cleanup-result,retention-verification}.json` in the development root.

Human review remains open: repeat the first-Imp route and lure several enemies
together; check immediate Chameleon/Invisibility application/removal. Dense-group
performance remains unresolved. The next substantial target is preparation for
nearby actors without a pursuit and remaining per-tick owner reads, preserving
current collision, awareness and custom-provider dispatch. No broad regression
matrix, comprehensive checkpoint, Windows export or parent/milestone acceptance
is claimed; those gates remain deferred awaiting explicit user authorization.
