# Privateer’s Hold — Orc Shaman casting slowdown

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Reproduce, diagnose, fix and verify the large frame-rate drop the player
sees around an Orc Shaman casting buffs on itself.** Deliver the repair and
a short, repeatable fixture in one of the two Shaman rooms the player saw.
The visible cast is a timing clue. Establish whether the cost occurs during
decision-making, release, the lifetime of a buff, presentation or elsewhere.
Check for both isolated hitches and sustained frame loss.

Follow [AGENTS.md](../../../AGENTS.md), the [PH playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md),
[review-performance](../../../.agents/skills/review-performance/SKILL.md)
and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Check current Git status and interfaces. Prepared at `51a902d` from source
inspection only. Use isolated storage. A new game is fine. Leave user saves,
settings, mods and unrelated changes intact. Keep changes uncommitted.

## Start inside a real Shaman room

1. Locate both `dungeon-orc-shaman` residents in the resolved Explore
   Privateer’s Hold population. Check `core.world.population.state.sources`
   against the live actor IDs, placement/record, room geometry and positions.
   The [layout](../../../main_project/content/scenarios/ph_geometry_layout.json)
   uses the [weighted population](../../../main_project/content/npc/caster_population.json).
   [WORLD](../../../main_project/scripts/world/dungeon_population.gd) shares
   the result for matching profile and classic flags. The only two-member
   group in the current layout is flag 6, **placement-00002/record-00027**
   (`B0000009.RDB`) and **placement-00003/record-00025** (`B0000006.RDB`).
   These are leads if the visit rolled exactly two Shamans. Confirm the
   assignments. Do not assume every seed gives the same enemies or use
   the adjacent back-room Orcs as substitutes.
2. Reuse a reproducible population seed and add a small selectable fixture
   with a checked **player start inside one confirmed room**, facing the
   existing Shaman with enough space to observe its behavior. Use the local
   arrival pattern in [ph_back_room_cases.gd](../../../main_project/tests/ph_back_room_cases.gd)
   and [install_markers](../../../main_project/tests/ph_border_slopes.gd).
   Keep normal PH geometry, population, relevance, doors, sight, physics
   and gameplay active. Skip the walk from the starting cave. If the original
   roll is unavailable, reproduce the pair with a deterministic seed or a
   fixture-only assignment at those original markers. Document any override.
   Keep it out of shipped play. Use the second room only if useful to
   distinguish local geometry or neighboring AI costs.
3. Smoke-test the spawn, valid footing, actor identity, available magicka,
   active scheduling, hostility, target and live tracking. Watch for Orcish
   pacification on first detection. Establish a repeatable opportunity for
   self-casting using player position, facing, inputs and seed. Observe
   **autonomous** selection, cast start, release and an actual buff on the
   Shaman. A cast animation alone is insufficient. A missed or pacified
   encounter cannot count as a successful reproduction.

## Identify the expensive frames before changing gameplay code

Read the relevant delivery entries in [IMP-041](../tasks/IMP-041.md),
[NPC-016](../../design/systems/NPC/NPC-016.md), [enemy spellcasting](../ENEMY_SPELLCASTING_CONTRACT.md),
[casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md) and [timed effects](../MAGIC_TIMED_EFFECTS_CONTRACT.md).
Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
The [Imp investigation](../evidence/PH-IMP-AUTOMAP-PERFORMANCE-2026-12-11.md)
covered tactical queries and player activity flushes. The
[concealment investigation](../evidence/PH-CONCEALMENT-PERFORMANCE-2026-12-11.md)
found recurring calendar work. Neither measured this encounter. Establish
a fresh baseline. Paths below are under `main_project/`.

* Start with `scripts/session/session_shell.gd` phase timings, especially
  `calendar_usec`, `sensing_usec`, `enemy_spells_usec` and `magic_usec`.
  Reuse the per-actor timings, cast/release signals and physics-to-draw
  observations in `tests/ph_imp_performance_cases.gd`. Keep extra observers
  bounded, opt-in and cheap. Check the symptom with detailed tracing off.
* Trace `scripts/npc/spellcasting.gd` from `advance` through `_progress_actor`,
  `_candidates`, `_aim` and `release_aim`. The current
  [Shaman](../../../main_project/content/npc/casters.json) has **15 spells**.
  [Stock tactics](../../../main_project/content/npc/spellcasting.json) have
  62.5 ms opportunities and 1/16 self-cast odds. An eligible opportunity
  can consider the entire list **before** the start roll. Count work on
  failed rolls too. Inspect selection capture, `ai_useful`, `npc_affordable`,
  current effect and actor reads, sorting/copying, range, ally and contact
  queries. Measure call counts and inclusive cost before choosing a fix.
* Follow the winning action through `scripts/magic/spellbook.gd`,
  `health_effects.gd`, `casting.gd`, `timed_effects.gd` and `timed_calendar.gd`.
  Check release validation, debit, effect application, refresh, calendar
  boundaries and expiry. Inspect `scripts/av/enemy_visuals.gd` and
  `spell_presentation.gd` for first-use resources, animation, VFX and audio
  when implicated. Account for concurrent sensing, movement, doors and
  other scheduled actors. Separate main-thread work from draw delays.
* Compare quiet room, active pursuit with no release, wind-up, release,
  recovery, one or more live buffs and return to normal. Label actual spell
  IDs and distinguish first use from repeated casts. Compare a non-concealment
  buff such as Shield with Invisibility or Chameleon if needed. A test-only
  restricted list or forced chance can isolate a cost. Always return to
  the full stock list and odds for the final comparison.

Record exact before/after run roots, revisions, seeds, player route, actors,
settings, renderer, cap, warmup/cache and capture options. Keep physics at
60 Hz. Compare matched rendered frame intervals (median, p95, worst and
nearby frames), ticks per draw, sample counts and phase times against cast
events. Include the measurable work that explains the result. Repeat a
short window if noise obscures it. Keep first-use and steady-state results
separate. Verify equivalent spell choices, payments, effects and RNG on a
fixed-step trace. Describe any divergence. A higher average FPS or a faster
helper alone cannot establish that the player’s hitch is resolved.

## Repair and prove it

Fix the measured cause at its owning system. Preserve authored order,
eligibility, uniform choice, odds, attack opportunities, melee and bow
arbitration, fresh target/aim checks, interruption, release, costs, buff
stacking and expiry, feedback and exact retries. Avoid slowing AI, removing
spells, suppressing cues or changing the encounter to hide work. Keep idle
work small. Check that costs did not move to startup or the next frame.
For new caching or batching specify freshness, callback boundaries,
invalidation, consumers and retirement. Preserve [state lifetime](../STATE_LIFETIME_POLICY.md)
and native SAVE boundaries. Keep profiling state out of saves.

* Add a maintained regression at the affected boundary. Pair a reliable
  measure of avoided work with gameplay assertions. Run the short room case
  independently headless and rendered. Keep the rendered game loop live.
  If a shared path changes, use a focused control such as a normal offensive
  cast, another caster or an unaffected melee encounter. Check relevant
  rejection, retry and restore paths only where affected.
* Existing selectors include `& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage basic`
  and `-Stage boundaries`. Read [their setup](../../../main_project/tests/enemy_spellcasting_cases.gd)
  first. Some stages replace tactics, spell lists or population. They do
  not demonstrate stock room performance. Add a named local selector and
  document the exact command to run it. The population launcher currently
  limits `-CapturePerformance` to `performance-combat`. Keep custom room
  traces separate. For that existing control only, `-BaselineRun` takes
  the original trace directory and the offline comparator takes the two
  completed `performance-combat-profile.json` files.
* Finish with a [focused mod support review](../../../.agents/skills/review-mod-support/SKILL.md).
  Check affected package and loose overrides, alternate lists, priorities,
  costs, effects and custom providers. Keep the shared fix independent of
  Shaman IDs, spell names and list length. Fix and recheck in-scope findings.

Update affected evidence and contracts. Report the root cause, before/after
numbers, remaining spikes or uncertainty, files changed, exact checks and
the shortest in-room human retest. If the visible slowdown remains, continue
tracing it and distinguish measured improvements from unresolved symptoms.
Follow [cleanup guidance](../RUN_ARTIFACT_CLEANUP.md) for this task’s outputs.
Leave PH-21, unrelated tuning, broad verification and exports out of scope.
