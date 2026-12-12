# PH movement traits and creature audio · 2026-12-12

[Assignment](../handoffs/PH-POLISH-STATIC-TRAITS-AUDIO-PERFORMANCE-PROMPT.md)
on clean Work 85, `df9f288`. The preceding runtime reads and waiting work are
already included. Production remains at 60 Hz. No physics, AI, population,
clip, probability, gameplay RNG, mod precedence, native adapter or SAVE schema
change. No new third-party source, data or license.

## Measured impact

Each row is one independent unprofiled 20-second production-paced run.
Times in ms, distributions mean / median / p95. Motion and presentation are
mean physics phases. Lower is better for times.

| Stage | Frames / ticks | FPS | Frame | Physics | Player motion | Presentation |
|---|---:|---:|---|---|---:|---:|
| Before |490 / 1200|24.54|40.75 / 34.70 / 72.83|14.215 / 13.494 / 17.849|3.049|1.019|
| Traits |525 / 1203|26.25|38.09 / 33.52 / 71.87|14.080 / 13.266 / 18.343|2.831|1.034|
| First combined |568 / 1201|28.40|35.22 / 33.21 / 56.94|13.926 / 13.287 / 17.341|2.798|1.000|
| Delivered combined |528 / 1202|26.46|37.79 / 34.11 / 60.60|13.998 / 13.333 / 17.799|2.831|0.946|

Traits saved 0.218 ms in motion and coincided with +1.71 FPS. Final audio
saved 0.088 ms in presentation versus traits alone (+0.21 FPS). Combined
physics fell 0.217 ms and FPS rose 1.92 (7.8%). The first audio version still
called the scheduler for expired distant timers. The revision that avoids
that work measured lower CPU cost in the affected phase even though overall
FPS fell versus the prototype. Catch-up and frame variance swamp small deltas.
These samples establish reduced preparation, with limited precision for FPS.
NPC movement (3.712 ms) and sensing (3.650 ms) still dominate. Dense pursuit
remains well short of 60 FPS.

Separate function captures below use **calls per capture · self / inclusive
ms per physics tick**. Inclusive rows overlap. Profiling slows rendering
substantially (7.65 / 8.61 / 8.72 / 8.46 FPS in stage order). All eight
courses passed 85 assertions each. All captures started and ended with no
dropped messages. Full rows including rates and intermediate results are in
`measurements.json`.

| Function | Before (1206 ticks) | Traits (1202) | Delivered (1203) |
|---|---|---|---|
| CHAR _career |2414 · .0491 / .2200|2 · <.0001 / .0002|6 · .0001 / .0005|
| native_ground_traits |2412 · .0258 / .2757|2404 · .0089 / .0303|2406 · .0089 / .0306|
| AV _advance_audio |49446 · .1062 / .4029|49282 · .1081 / .4105|49323 · .1654 / .2969|
| Scheduler advance |49446 · .0558 / .0605|49282 · .0537 / .0584|71 · .0002 / .0005|
| COMBAT presentation, all callers |57852 · .0550 / .0746|58449 · .0560 / .0749|9033 · .0095 / .0130|
| COMBAT presentation_attack_id |—|—|49323 · .0143 / .0208|
| Combat preferences value |49607 · .0571 / .0647|49462 · .0576 / .0648|49500 · .0142 / .0214|

Ground remains two calls/tick, with zero new trait preparations in both
warmed captures. Audio remains 41 advances/tick. Its own branching costs
more, while inclusive cost falls 28% versus traits alone. The first combined
capture still dispatched 36,734 scheduler calls and spent .3877 ms/tick in
audio. No subtraction of overlapping rows or equivalence between profiled
and natural times is assumed.

## Reproduction and identities

Godot 4.7.2 stable ed1daf0bf, Windows D3D12 Forward+ Intel UHD 630,
1152×648 (all eight room captures), VSync on, uncapped. Run from repository
root with `main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus
frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360`.
Each stage ran alone, first natural then with the copied loopback listener
and ProfilePort 6027. Same 45 bodies/sprites, five pursuing rats, other
scheduled residents, all AI, ordinary flat terrain, zero-byte gameplay seed
(32 bytes), DATA opening and fixed inputs. Only the crowd fixture sets
cosmetic seed 241216 before population entry.

Under `main_project/tests/.runs/ph-static-audio/`, `owned-roots.json` lists
all 12 exact roots. `measurements.json` maps labels to full run paths.
Each population root includes source, engine and classic manifests, fixture
and result. SHA-256 prefixes for the crowd fixture, audio JSON and classic
manifest are 202B158B6CD9, 01755E34ED42 and CC94FD2116 throughout.

| Label (+ prof for listener run) | CHAR actor_state | AV enemy_visuals | Natural / profiled root suffixes (first 8) |
|---|---|---|---|
| base |4D95FFBB4FAA|37DBF24D134D|3fc22e28 / f02215d4|
| traits |43A5B573978A|37DBF24D134D|6ddc8046 / 2ca3958e|
| combined (prototype) |43A5B573978A|03AFC8B42ED3|06f4501d / a75e32a9|
| final |43A5B573978A|DDBB7C9BFC4C|e3005a77 / cdf21cfa|

## Ownership and checks

- CHAR `actor_state.gd`, `runtime_actor_read.gd`, `magic_modifiers.gd`.
  [Lifetime and source checks](../../../main_project/scripts/char/README.md)
  follow the actual entry, including replacement outside ordinary publication.
  DATA resolves stock or overridden class flags. Only the two booleans are
  retained on demand. Custom providers keep ordinary reads. The bridge and
  [activity revision rules](../ORDINARY_ACTIVITY_STATE_CONTRACT.md) are unchanged.
- AV `enemy_visuals.gd`, `enemy_audio_schedule.gd`, `combat_preferences.gd`
  and COMBAT `enemy_attacks.gd`. [Audio lifetime](../M2_LOCAL_PRESENTATION_CONTRACT.md)
  and [current ID](../COMBAT_IMPACT_STATE_CONTRACT.md) keep one binding per
  visual and no subscriptions or history. The attract target shortcut already
  existed. New work skips unused stock edge reads, full attack projections,
  premature range checks and idle scheduler dispatch. Preferences remain live
  with shared constant defaults. Clip resolution, budgets, muffling and
  corpse-ready playback are unchanged.
- Small scripts run with `--path main_project --script res://tests/<name>.gd`
  and isolated APPDATA/LOCALAPPDATA, independently with and without
  `--headless`. `movement_trait_cases` 20/20 each (traitH/R), including
  stock/custom, registry replacement, stale ticket, removed and missing
  inputs, callback counts, fatigue, unsupported sources, live slow fall,
  ground/air/dry climb and retirement. `npc_runtime_read_cases` 56 headless
  on the earlier port change. No later change to that read interface.
- `enemy_audio_schedule_cases` 277 baseline smoke, 281 extended headless.
  `enemy_audio_preparation_cases` 49 each (audioH/R). Fixed seed 135 compares
  against unconditional scheduling, including timed distance expiry/re-entry,
  chance, repeated/cancelled attacks, silent policy, legacy order, Voices Off,
  repeat/pause, custom reads, replacement and defeat during callbacks.
  Initial prep1 fixture lacked a move animation and failed. Adding the missing
  state fixed setup. Later test-only additions extend coverage without changing
  the measured code. `local_audio_clip_cases` passed 13 headless checks.
- Rendered `-Focus feedback-mod` (8599c167), 350 passed.
  `enemy_slice_feedback_mod_cases.gd` verifies installed and loose publication,
  actual positional stream playback, mute and volume zero, restored gain and
  immediate actor-specific silence with a second live source and separate fall
  source. The defeat callback is controlled. No new gameplay kill, body-fall
  causality test or hardware listening claim. The [earlier death
  course](PH-ENEMY-AUDIO-DOORS-2026-12-08.md) covers the unchanged NPC
  notification and corpse-ready producer under its original identity.
- New headless `-Focus motion` in `verify_ph_population.ps1` and
  `ph_population_cases.gd` (0d8e3678), 18 writer + 18 independent reader.
  Stock save and load, actual bound ground/air/climb facts, rebuilt CHAR
  preparation, creature binding, no replay and release. Initial 99999c96
  writer failed at base/automap before ordinary time initialized the visit.
  The fixture now runs two 60 Hz ticks and checks map and MOVE readiness.
  This change is confined to the new stage. The full population comparison
  remains intact. The engine's certificate-store diagnostic occurred during
  local checks and was handled by the existing harness.

The launchers compacted ten successful population roots. Verified recovery
archives include the failed writer's six disposable files. Only empty small
check directories and verified inactive disposable outputs were removed.
About 138 MB logical remain across these roots for reports, timing samples,
logs, profiles, images and inputs. No copied build, historical cleanup or
global measurement. The [previous open failures](PH-RUNTIME-READS-WAITING-2026-12-11.md)
remain unqualified here (relevance assumptions, enemy healing/publication,
population rules cache equality, blocked Imp route).

## Player review

Choose **Explore Privateer's Hold**, walk and run toward the rats, then pause
and resume. Listen for occasional idle calls and single attack starts. Toggle
Voices off and back on. Save in a quiet spot, return to title and load.
Check that movement resumes normally and there is no burst of old cues.

Human review, PH/IMP-016/024 parent and joint gates, milestone qualification,
comprehensive regression, stress and platform checks and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
