# IMP-035 · Remaining climate, light and ambient presentation

Implement the remaining [IMP-035](../tasks/IMP-035.md) work as **one
connected M3 assignment** in `C:\Godot\Projects\Daggerfall_GD`, Windows
first on Godot 4.7.2. Follow [AGENTS.md](../../../AGENTS.md) and the
repository [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
workflow. Deliver working gameplay integration, replaceable content,
maintained focused checks, documentation, evidence and a closing mod
support review with repairs. Script paths start at `main_project/scripts/`.

The post-PH integration policy applies. Fixtures may shorten setup. Ship
each behavior through ordinary owners and controls, and prove its real
consequence before claiming integration.

**Playable result.** Continue through validated setup to the optional
startup movie and title. Start a character outside, see a classic sky,
hear the current setting, watch the city lamps change and enter a building
during rain. Wait across a weather boundary, save inside and return to the
street after a cold load. The view, sound, music and gameplay exposure
agree with the new time and location from the first visible frame.
Fast Travel to a different setting and verify the same handoff. Use short
separate cases for water, storm retargeting, dungeon and death.

## Current baseline and scope

Recheck status, history, actual callers and current evidence before edits.
At preparation HEAD was `d2ae6b80`. All formal prerequisites are accepted
including [IMP-008 playback](../evidence/IMP-008-increment-3-2026-11-21.md#acceptance-and-next-handoff),
[IMP-014 time](../tasks/IMP-014.md), [IMP-024 via M2](../evidence/M2-ACCEPTANCE-2026-12-22.md)
and [IMP-025 geography](../tasks/IMP-025.md). The user also accepted
[IMP-034](../evidence/IMP-034-WORK-2026-12-28.md#user-acceptance).
Preserve its live grants and environmental effects.

Read [all ten approved features](../tasks/IMP-035.md#approved-specifications-and-expected-functionality),
their [decisions and amendments](../../design/GAMEPLAY_DECISIONS.md) and
[owner boundaries](../tasks/IMP-035.md#prerequisites-and-proposed-integration)
including GAD-04/05/07/11 and applicable GAD-02/06. Check the
[backlog](../TASK_BACKLOG.md), [graph](../DEPENDENCY_GRAPH.md),
[second audit](../PRE_IMPLEMENTATION_AUDIT_2.md), [readiness](../IMPLEMENTATION_READINESS.md),
[roadmap](../ROADMAP.md) and [M3](../MILESTONES.md#m3). Treat the
[four approved groups](../tasks/IMP-035.md#approved-environment-increments)
as one checklist. Map each criterion to existing proof, an implementation
gap or a named later integration. Reuse accepted providers.

- [Fast Travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#what-runs)
  already resolves daily group weather, regional daylight, route exposure,
  covered lighting, precipitation and arrival. [New Game](../evidence/IMP-036-1-STARTS-2026-12-27.md#construction-lifetime-and-restore)
  supplies both starts and guarded initial weather. Preserve the
  [accepted opening](../evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance).
- PH delivered [distance-based dungeon lighting](../evidence/PH-18-DISTANCE-LIGHTING-2026-12-16.md),
  [portable lights](../evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md),
  positional fire loops, [dungeon spots](../../../main_project/scripts/av/DUNGEON_AMBIENCE.md)
  and [dungeon music](../../../main_project/scripts/av/DUNGEON_MUSIC.md).
  Keep their mod IDs, preferences, recovery and measured optimizations.
  The earlier 24-light cap is superseded.
- Apply [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
  before changing presentation. Use pinned DFU 1.1.1 under
  `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/`. The source
  leads below are relative to `Scripts/` unless specified. Trace actual
  call sites, resources, controls, strings, timing and dismissal. Respect
  approved differences. Record provenance and unverified details. Keep
  classic inputs and reference material read-only.

## Weather, sunlight and native continuation

Extend TIME-005/006/007/018 through `time/exterior_climate.gd`,
`data/travel_policy.gd`, `rule/session_randomness.gd`,
`time/calendar_crossings.gd` and the [due-work scheduler](../../../main_project/scripts/time/SCHEDULER.md#chronology-budgets-and-recovery).
Trace `Resources/WeatherTable.json` under Assets, `Game/Weather/Weather.cs`,
`Game/WeatherManager.cs` and `Game/SunlightManager.cs`.

- Preserve the six stock groups, climate mappings, seven stock outcomes
  and seasonal weights including Desert summer 85 Sunny / 15 Cloudy.
  Replace closed ID assumptions across selection, validation, SAVE and
  AV with stable validated profiles. Use ordered half-open weighted ranges,
  exclude zero weights and isolate weather RNG. Allow mod groups, IDs,
  mappings and intervals. Weather visuals alone confer no gameplay rule.
- Stock results belong to group and calendar date until next midnight.
  Use the incoming season. Share across locations and retain while away
  or indoors. Preserve the opening ticket's single authorized stock draw.
  Implement [variable schedules](../../design/systems/TIME/TIME-005.md#mod-variable-duration-schedule)
  from committed character start with positive game-hour ranges resolved
  at millisecond precision. Retain type, profile and exclusive end. Chain
  from that end using its season, even across midnight. Repeated types
  advance the interval without restarting the same blend.
- The current minute callback clears daily groups and skips indoor and
  travelling refresh. Handle exact boundaries and interrupted advances
  with bounded chronological work, including sub-minute ends. Supply
  historical context only where required, skip cosmetic history and never
  commit beyond actual elapsed time. No draws from queries, quotes,
  cancellation, duplicate delivery, render refresh or load.
- Publish coherent committed time, geography, location, weather and
  exposure before notification. Preserve `quest/task_pass.gd` outdoor-only
  weather reads, check `quest/definition_parser.gd` for fixed IDs and
  preserve `npc/civilian_population.gd` day/night behavior. A pending
  location needs readiness, never a fabricated selection.
- Daylight is `[06:00, 18:00)` and scheduled city lights `[17:00, 08:00)`.
  Resolve region-season, region, season, then default. Supply exact
  TIME-003 markers and refresh on context changes without a clock tick.
  Connect the existing city-light flag to real eligible settlement
  fixtures. Respect local overrides and independent portable-light fuel.
- Resolve per-actor exposure from WORLD/LOC shelter and authored openings.
  Check `magic/career_passives.gd` including its cached hours and prison
  shortcut, `time/fast_travel.gd` route slices, interrupted placement,
  resting and waiting. Keep sun, holy, regeneration and magery predicates
  distinct. Rain, shadows, windows and torchlight cannot shelter or expose
  an actor. Use actual leg context at due instants. Unknown required
  context must fail explicitly. Leave real arrest, court and custody
  production to IMP-063/044. Exercise the approved consumer with controlled
  inputs until those providers exist.

### Save and reveal

TIME owns the facts. Coordinate the existing WORLD-carried weather
payload in `world/local_session.gd` with [native world continuation](../SAVE_NATIVE_OWNER_CONTRACT.md#world-continuation-imp-026-increment-4).
Validate required group, definition, geography, clock, interval and
cross-owner links before replacement. Preserve current and offscreen
selections under compatible future weight or duration changes. Apply
new policy only at the next unresolved selection. Follow RULE-003 for
fresh future randomness. No migrations or weather history.

Restore exact timestamp, fractional remainder and retained weather under
suspension before ordinary initialization. Resolve position, exposure,
saved effect phase and any supported outstanding work in
[TIME-018 order](../../design/systems/TIME/TIME-018.md#restoration-order).
No fresh weather, replayed hazard, elapsed boundary, travel payment or
splash. Preserve the outgoing session on preflight failure. Keep late
required failures covered for CORE recovery. Rebuild AV from current
context. Save no emitters, fades, voices, movie cursors or shuffle history.

## Sky, atmosphere, water and environmental audio

Trace `session/m2_entry_provider.gd` arrival_lighting and save_complete,
`session/session_shell.gd` present_arrival, WORLD movement and scene
retirement. Use one composition path per eligible view across New Game,
seamless crossings, buildings, dungeons, travel, retry and load. Distinguish
required context readiness from optional playback. During live changes
blend changed channels from the current visible or audible state. Support
zero duration. Do not restart unchanged targets. Prepare covered destination
views directly before reveal. Reject late work by session, location,
activation, view and content identity.

- **AV-003.** `av/exterior_lighting.gd` currently uses a procedural sky,
  fixed weather multipliers and a half-second tween. Deliver the approved
  classic imagery through DATA and AV. Check `API/SkyFile.cs` and
  `Internal/DaggerfallSky.cs` ApplyTimeAndSpace, LoadCurrentSky and
  SetSkyFogColor. Verify SKYxx.DAT orientation, east/west records,
  indexed palettes, valid frames, climate base, season and rain/snow
  variants. Fit the nonlinear progression to resolved dawn and dusk,
  faster at the ends. Clear nights use night art and optional stars.
  Stock inclement nights use frame zero of the selected weather sky
  without clear-night stars. Derive horizon color from that same view.
  Support validated image, mapping, curve, stars and compatible provider
  overrides. Integrate `av/view_composition.gd`, including color and
  sky exclusion, capture and first-frame readiness.
- **AV-004.** Compose exterior fog, ambient and directional light, bounded
  precipitation and local overrides. Keep enclosed rooms and dungeons
  on local lighting, fog and ambience. No direct outdoor precipitation
  or sound by default. Support authored window or portal views, roof rain,
  distant thunder and bounded exposed zones. Prove one compatible authored
  view and a missing optional dependency with usable interior and diagnostic.
  Preserve fixed, held and magical light ownership, material emission,
  the current distance selector and floating-origin continuity.
- Follow `Game/UnderwaterFog.cs`, `Game/PlayerAmbientLight.cs` and the
  existing `move/placement_authority.gd` traversal_water_context,
  `loc/dungeon_assembly.gd` movement_water and `world/terrain_coverage.gd`.
  Use committed pose, posture and validated depth at a stable eye point.
  Immersion is independent of swimming, breath and cosmetic bob. Surface-only
  water never submerges the view. Apply tint, fog and attenuation over a
  still-current base. Preserve continuous pool seams and rebases. Surface
  into the latest atmosphere. Use real flooded geometry now. Leave wider
  traversal qualification with [IMP-040](../tasks/IMP-040.md).
- **AV-010.** Trace `Game/AmbientEffectsPlayer.cs` ApplyPresets and
  its actual loop, spot, video and lightning callers. Extend
  `av/local_audio.gd`, `av/dungeon_scenery_audio.gd`,
  `av/dungeon_ambience.gd` and `av/ambience_requests.gd`. Supply classic
  eligible rain, night, daytime, water, cemetery, storm and local layers.
  Support coexistence, named overrides, exclusive groups, priority,
  distance, muffling, anchors and distant cues. Keep an unchanged stream
  loop at its current cursor while weather changes. Use isolated cosmetic
  draws, suppress stale spots on pause or cover and resume without bursts.
  Schedule paired thunder and lightning from one occurrence with declared
  offsets. Apply live AV-008 Flashing Effects Normal, Reduced and Off to
  stock and mod flashes. Thunder stays eligible. Never drive NPC hearing,
  visibility, targeting or weather from these effects.

## Music selection and playback

Extend the existing requester in `av/dungeon_music.gd`, the dungeon-only
`world/local_session.gd` music_site query and `data/dungeon_music_policy.gd`.
Use one AV-011 selector across settings. Keep `av/music_playback.gd`
responsible for AV-012 instances. Follow `Game/SongManager.cs`
UpdatePlayerMusicTime, AssignPlaylist and SelectCurrentSong through
`Internal/DaggerfallSongPlayer.cs`. Preserve ordered logical IDs.
Use only authorized local media and permitted test assets.

- Use the approved court priority, special areas, dungeon exterior and
  interior, graveyard, settlement, wilderness and actual building mappings
  including tavern, shop, guild, temple and palace. Resolve these from
  committed site, building and faction metadata, never localized names.
  Check outdoor daytime weather groups including Fog with Overcast and
  Thunder with Rain.
  Nights use the applicable night pool. At selection compute classic
  day D from `time/calendar.gd` to_classic minutes divided by 1,440
  with integer division. Tavern uses D modulo pool size. Keep the dungeon
  Unknown2 XOR shifted region selector, first compatible D-seeded draw for
  ordinary daily pools and isolated Mages Guild randomness. Preserve
  presentation-only choices across retries. Pin the opening classic minute
  523530 to day 363 and the existing PH seed 4382 to index zero. Verify
  a real tavern transition and the controlled court override.
- Switch promptly when entering or leaving a distinct setting once ready.
  Outdoor weather/daylight changes wait for the current end or eligible
  loop boundary and take only the latest context. Midnight or a new
  location with the same playlist updates the next choice. Continue an
  already audible selection. Retarget from live gains even with all voices
  occupied. Preserve independent cursors and captured banks, bounded
  preparation, stale rejection, exact retirement and eligible fallback.
  Test interruption across recorded and MIDI backends, mute and resume.
- Preserve [native playback](../../../main_project/scripts/av/NATIVE_PLAYBACK.md)
  and the [media contract](../MEDIA_FORMAT_CONTRACT.md#backend-acceptance).
  Reuse pinned FluidSynth, FFmpeg, default SF2 and existing optional archive
  lookup. Follow `data/media_replacements.gd`, `av/media_preferences.gd`
  and `startup/provider_boundary.gd` including the MIDI-export precheck.
  A missing optional saved bank reports fallback to validated default.
  A present invalid selection takes explicit content recovery. An unavailable
  default classifies MIDI failure while eligible recorded WAV and Ogg
  Vorbis playback remains usable. Capture changes on the next MIDI
  admission. Check tempo, loops, natural endings and bounded failure
  handling. No playlist rerolls from backend housekeeping.

## Cinematics and title entry

Implement remaining AV-013 behavior using `av/video_playback.gd`.
Trace `Game/DaggerfallUI.cs` InitGame and
`Game/UserInterfaceWindows/DaggerfallVidPlayerWindow.cs` Setup and Update.
Keep these owner policies separate.

- **First title entry.** The normal provider currently leaves the optional
  startup video undeclared. Connect original `ANIM0001.VID` through
  `data/classic_access.gd`, `startup/startup_controller.gd`, shell
  synchronization and `session/session_lifecycle.gd` startup_route_changed.
  Apply [UI-008](../../design/systems/UI/UI-008.md) after setup and successful
  validation, before usable title input or menu_ready. Default on with
  a separate application setting. Finish, skip, disabled or missing/failed
  playback satisfies this step once per launch. Keep resolution through
  menu retry and later returns. Failure before reaching it does not consume
  it. Changing the setting never starts playback. Preserve the cleaned
  title menu and media-independent setup recovery.
- **New Game.** Preserve `session/creation_cinematics.gd`, the three
  `creation.intro.*` targets, independent preference, cancellation,
  preflight ticket, single continuation and gameplay opening order.
- **Death.** Preserve [CORE-008](../../design/systems/CORE/CORE-008.md)
  and the real death_movie handoff after teardown. Original
  `ANIM0012.VID` once, early skip, silent bypass to the normal menu on
  playback failure, no substitute notice, resurrection or retry replay.
  Voluntary return plays neither death nor another startup clip.
- Allow validated replacements only where authorized. Preserve explicit
  invalid-content recovery, centered uncropped display aspect, synchronized
  audio and independent presentation time. Support authorized classic
  VID, WebM, MP4 and video-only profiles under the verified adapter limits.
  Apply owner rules before player preference and authored skip policy.
  Startup and death always accept any fresh digital button, including
  unbound keys, mouse and controller. Fence held input, repeats, motion,
  drift and focus changes. Consume the skip activation through release.
- Check the classic request branch which currently drops the requested
  ambience gain. Support default suppression, authored keep and duck
  consistently. Resolve the lowest applicable gain, including active
  scenery loops. Release only the ending attempt's requests and resume
  current context. Exercise natural finish, skip, failure and cancellation
  during preparation and playback. Emit exactly one classified terminal
  after worker, mixer, texture, HUD, cursor, input and ambience cleanup.
  Ignore duplicate or late callbacks. The requester alone advances flow.

## Focused verification in the playable game

Follow [state lifetime](../STATE_LIFETIME_POLICY.md). Document each new
fact's owner, purpose, consumers, release and SAVE boundary. Retain only
live state and required pending work. No cumulative observation or retry
histories. Release consumed results and retired resources.

Before editing compare event-driven context changes and indexed deadlines
with polling, and bounded frame preparation with eager sky loading. Follow
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) and
[matched comparisons](../TARGETED_VERIFICATION.md#compare-costs). Measure
affected selectors below serially before and after with the same full
adapters, mode, seed, DATA opening clock, input, fixed capture settings
and isolated fresh caches. Keep warm reuse separate. For new paths compare
meaningful states. Separate startup, first visible frame, steady and hidden
work, boundary changes, storm, retarget and retirement. Record actual
outcomes, frame gaps, uploads, physics queries, active voices, queue depth,
underruns and relevant memory. Compare a representative increase in
profiles or active lights separately. Reuse [music measurements](../evidence/PH-19-DUNGEON-MUSIC-WORKFLOW-FOLLOWUP-2026-12-13.md#4-playback-cost-plan)
only within their limits. Fix avoidable regressions. For shipped DATA
changes run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile all deltas from [75 domains, 97 resources and 41,213 records](../evidence/IMP-034-WORK-2026-12-28.md#independent-implementation-review)
and repeat after corrections.

**No full PH walkthrough.** Use disposable storage. Start outside, at
the doorway, in the flooded room or just before a boundary. Separate
controlled setup from real gameplay. No production test switches.
Adapt existing harnesses to the new startup step. Tests unrelated to the
clip can use its real disabled preference. Smoke-test setup, narrow owner
and rejection cases first. Batch fixes before repeating affected routes.

Choose relevant DEV-014 starting points from the root in PowerShell 7.
Extend maintained coverage for new behavior. These commands are examples
for targeted runs.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
& ./main_project/tools/verify_magic_water.ps1 -Mode headless -Stage phase-native
& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage ambience
& ./main_project/tools/verify_ph_dungeon_music.ps1 -Mode headless -Stage references
& ./main_project/tools/verify_ph_dungeon_music.ps1 -Mode rendered -Stage rapid
& ./main_project/tools/verify_magic_water.ps1 -Mode rendered -Stage basic
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-clips
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-writer
```

- Pin exact millisecond endpoints, RNG counts and accepted/rejected
  outcomes. Compare small steps and an interrupted multi-day advance
  with a season change, a variable interval across midnight, offscreen
  return, duplicate notification and same-target transition. Check two
  actors with different shelter, a live vulnerability across save/load
  and real route exposure without duplicated cost or damage.
- Extend [Fast Travel](../../../main_project/tests/fast_travel_cases.gd)
  and [created play](../../../main_project/tests/created_entry_cases.gd).
  For a cold reader pass the absolute writer root as `$writer` to
  `verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-reader -ReadRun $writer`.
  For created play use `profile_launch.ps1 -Mode headless -Stage created-outside`
  then `-Mode headless -Stage created-travel -TitleSeed $outside` using
  its absolute writer root. Retain the installed
  [fixture](../../../main_project/tests/fixtures/created_powers.json)
  at `user/Overrides/powers.json` in both processes. Use the market for
  permitted indoor loiter. Preserve the current outdoor refusal and prior G, ward and
  merchant assertions. Assert first uncovered frame, actual door pair,
  weather and audio before and after waiting, travel and load. Include
  a fresh-process interior restore during a storm before going outside.
  Check changed future odds, unavailable required ID, optional art loss,
  repair using the same generation and stale readiness.
- Extend [real swim and posture](../../../main_project/tests/magic_water_cases.gd)
  for storm during a dive and surfacing, unchanged breath and detection,
  and immediate underwater restoration. Add separate-process restore
  where needed. The existing water reload alone is in-process.
- Exercise the real title, [creation](../../../main_project/tests/creation_cinematic_cases.gd)
  and [death](../../../main_project/tests/lethal_event_cases.gd) consumers.
  Check startup disabled, held Continue, fresh skip, cancellation, missing
  movie, retry and voluntary return. Use a representative permitted
  timestamped replacement for framing and sync. Use the media contract's
  two-frame tolerance at 30 fps for its marker fixture. Verify live application,
  rejection, failed persistence and fresh-process relaunch of changed
  preferences through stock controls.
- Independently compare settled stock renders at equivalent scale with
  available DFU references and source measurements. Check day/night,
  weather, immersion, movie fit, settings, localization, clipping, focus
  and cue timing. Use [music](../../../main_project/tests/ph_dungeon_music_cases.gd)
  and [ambience](../../../main_project/tests/dungeon_ambience_cases.gd)
  to measure mixer continuity, boundary timing and cleanup. Pin tolerances
  before testing. Separate headless logic, rendered interaction, mixer
  measurements and actual listening. Record unverified human checks
  and a short reproducible player route. Fix in-scope discrepancies.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Use isolated installed folder, dependent ZIP and loose inputs through
actual discovery, validation, deterministic precedence, atomic publication,
content lock, gameplay and reload. Follow [DATA-003](../../design/systems/DATA/DATA-003.md),
[DATA-022](../../design/systems/DATA/DATA-022.md) and
[DATA-023](../../design/systems/DATA/DATA-023.md).

- Demonstrate a new weather ID and interval, schedule override, altered
  sky/night profile, local fog or water treatment, roof rain or thunder,
  playlist or switch change, bank or recording and permitted movie policy.
  Combine representative overrides where useful. Follow stable winners
  to actual views, audio, controls, state and restoration. Verify existing
  dungeon mods and user media preferences keep working.
- Test invalid weights, durations, schedules, missing references, ambiguous
  precedence, malformed selected media and all three bank failures.
  Distinguish absence, invalid selection and optional runtime failure.
  Preserve prior publication, saved state and unrelated patches. Verify
  attribution when one package breaks a reference and another edits a
  different field. Repair and retry without stale caches or extra draws.
  Fix in-scope findings and repeat affected checks.

Update IMP-035, affected contracts, authoring examples, readiness and
indexes. Run `& ./tools/validate_documentation_indexes.ps1` and inspect
the diff. Report findings, repairs, commands, versions, costs, files,
[direct and reused evidence](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10),
freshness limits and exact gaps. Track each new root under
`main_project/tests/.runs/` (launch-audit, magic-water) and
`main_project/tests/.checks/` (ph-crossing, ph-scenery-audio,
ph-dungeon-music) from creation. Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive current-task outputs. Preserve unique evidence.

Leave changes uncommitted for user review. No automatic IMP-035 or M3
acceptance or M4 start. Keep [joint M3 scenarios](../MILESTONES.md#m3)
and later provider checks explicit. PH-25, comprehensive qualification,
broad regression, integration, corpus, stress, performance or platform
sweeps and Windows debug/release export builds and qualification,
including opening/death export checks, are **deferred, awaiting explicit
user instruction and authorization**.
