# Spell projectile and impact visuals/sounds

## Interface pause audit · 2026-12-19

The [menu rule](../M2_LOCAL_PRESENTATION_CONTRACT.md) requires every
active simulation pause to be a menu. Seven additional pause requests
overrode the window's marker across eight interactions. The window stack,
TIME's Rest menu and the affected requesters now share
[`acquire_menu_pause`](../../../main_project/scripts/session/session_gates.gd).
Existing callers retain their input, save, admission and HUD restrictions.
The extra marker is set at acquisition. Voice limits, per-frame gate
checks, mod-selected cues, owner lifetimes and SAVE state are unchanged.

The audit traced window opens, nested windows and simulation holds.
The following focused PH checks used stock views and production gates.

- Mod Preferences and Translation Import / Export opened above Pause.
  Recall, Dispel, Identify and Create Item each requested a choice while
  the previous spell was audible. Before the fix all six clips paused
  at entry. Afterwards each played to completion before dismissal.
  Gameplay, visual ages and RNG stayed frozen. A second technical hold
  paused audio. Closing never replayed an old clip. A spell whose own cue
  was still pending could start once after its choice closed.
- A mod fixture with both door powers prepared opened the Open/Lock
  choice at a real door. Its gate previously excluded menu playback.
  The test now waits for spatial mixing and checks actual cursor movement.
  The level allocation test follows Stop through the Rest result into the
  Character Sheet. An enemy clip paused during sleep and resumed under
  allocation. Both choices still blocked saves.
- Status, Spellbook, Automap and its help popup, Pause, Settings, Controls
  and the Load side of the shared Save/Load picker passed entry and exit
  checks for audio eligibility, simulation and input. The separate basic
  and Rest runs measured playback through completion.
- Code inspection covered other shared routes including quantity, details,
  discard, text, prompt, view fallback, creation and cinematic layers.
  Independent focus loss, controller loss, active time advancement,
  gameplay recovery, actual session replacement and shutdown retain their
  stronger holds. The menu exception still applies only to eligible
  already-started sounds.

Windows, Godot 4.7.2 `ed1daf0bf`, base `12c614b`, DATA opening and fixed
32-byte zero seed. Isolated reports under `main_project/tests/.runs/`
include per-run fixture and source identities. Before the fix, headless
`spell-presentation-headless-59073846b26e49ea9d8f201f0c6fed5c` failed
12 of 163 checks, `magic-objects-headless-f8dc673c369a4e1e8b84ce4d45c16db3`
failed 1 of 62 and `ph-rest-headless-86223b8aecf84c84b7675b42340877b5`
failed 2 of 24. The first green menus run
`spell-presentation-headless-03c8205ed17a457090935da5b11a0a07` passed
205 checks before the additional eight window routes.

| Tool and stage | Headless | Rendered |
| --- | --- | --- |
| `verify_spell_presentation.ps1 -Stage menus` | 222 passed · `spell-presentation-headless-15195b6c783440789e3bcc760d2b0914` | 228 passed · `spell-presentation-rendered-27c4ea414cd94043a4c20685ef4060c8` |
| `verify_magic_objects.ps1 -Stage doors` | 62 passed · `magic-objects-headless-c4ba1d1ece214697899b811fa33e2149` | 64 passed · `magic-objects-rendered-e406822da33d422fbbf5e07ccb1f6060` |
| `verify_ph_rest.ps1 -Stage progress-stop` | 24 passed · `ph-rest-headless-a06aae9a8c244fec870234079223d477` | 27 passed · `ph-rest-rendered-782a3b3d0f1d430a95bd73d32793816a` |
| `verify_spell_presentation.ps1 -Stage rest` | 122 passed · `spell-presentation-headless-638a59c60e4d4364b9b809383712ecba` | Headless recheck only |
| `verify_spell_presentation.ps1 -Stage basic` | 122 passed · `spell-presentation-headless-4774d2100c7d48c68c8f0b497a0b64fd` | Headless recheck only |

All 871 final assertions passed. The recorded source hashes for the eight
final runs match the working files. With the translation editor open, the
isolated impact bus recorded 6,656 stereo frames at 48 kHz with peak 0.405.
The WAV also had signal in its second half. Physical speakers were not
checked. The sandbox reported its usual root certificate store warning.
After all twelve processes exited, cleanup removed 30 cache files and
verified the remaining 219 reports, logs, inputs and captures (3,194,459
logical bytes). Comprehensive qualification and Windows exports remain
deferred pending explicit authorization.

## Rest menu playback · 2026-12-19

The earlier window checks missed R. The [Rest window](../../../main_project/scripts/ui/rest_view.gd)
takes only input. TIME has owned the simulation pause since December 8
and its token lacked the menu marker. Before the fix,
`spell-presentation-headless-df3992d435934f63b5217a1bf4ce47ad` opened all three expected
windows, but each paused its sound. TIME now marks this pause and uses the
existing [settlement hold](../REST_ACTIVITY_CONTRACT.md#gates-clock-and-ordering)
to suspend the exception during active sleep, loiter and required recovery.
The existing check on at most 16 voices gains a channel membership test
in the same scoped loop. No additional hold, timer, spell draw or SAVE data.

Windows, Godot 4.7.2 `ed1daf0bf`, base `678dd14`. These isolated PH runs
used the DATA opening and a fixed 32-byte zero seed. Roots below are in
`main_project/tests/.runs/`, with the launch fixture, source hashes and logs.

| Tool and stage | Headless | Rendered |
| --- | --- | --- |
| `verify_spell_presentation.ps1 -Stage rest` | 119 passed · `spell-presentation-headless-5bacb87b3025424280b33aca5272b217` | 125 passed · `spell-presentation-rendered-4e9fc176fd5d44839693d6fd5e1d15a6` |
| `verify_ph_rest.ps1 -Stage ui` | 34 passed · `ph-rest-headless-6764916817834472a7b7078cb137b45c` | 38 passed · `ph-rest-rendered-88c6db680f5d4ba49603432617972b0c` |

The new stage used R with a Fire Dart in flight (blocked message), at its
impact and after Lesser Healing recovery (selection). All three sounds
finished before dismissal. Time, flight state, impact age, vitals, practice
and gameplay RNG held steady. An independent hold still suspended audio.
Closing produced no replay. During Rest the isolated rendered impact bus
captured 6,144 stereo frames at 48 kHz, peak 0.405. The UI run checked
the duration prompt, sleep and settled result. Only launcher line endings
changed between the two audio runs. Physical speakers, comprehensive
qualification and exports remain unverified.

`ph-rest-headless-c4eb0474960c4a34b131d8f127ab350b` failed only its size
comparison. Headless stretch raised the minimum scale until both requests
hit the same artwork limit. The fixture now uses a temporary 1:1 canvas
for that comparison and restores the window. The original growth assertion
passed in both modes. No shipped layout changed.
After all six children exited, exact-root cleanup removed 20 cache files
and verified 84 retained files (1,262,873 logical bytes), including the
original failures, mixer recording and isolated inputs.

## Menu playback follow-up · 2026-12-19

Under [CORE-016-D07](../../design/GAMEPLAY_DECISIONS.md), the
[spell presenter](../../../main_project/scripts/av/spell_presentation.gd)
now requests `finish_in_menu` for cast and impact voices. Its December 9
submission path predated the December 15 menu rule. All casters and routes
use that path. Existing eligibility still gates new submissions. A stricter
simulation hold pauses playback even with a menu open. Only started spell
voices in the shared 16-voice budget gain the existing menu check. No new
timer, gameplay or SAVE state. See the [timing contract](../MAGIC_SPELL_PRESENTATION_CONTRACT.md#timing-preferences-and-lifetime).

Windows, Godot 4.7.2 `ed1daf0bf`, base `7ffcdbb`. Run
`main_project/tools/verify_spell_presentation.ps1` separately with the
mode and stage below. The PH fixture uses the real caster, windows and
mixer with controlled simulation ticks, DATA opening and a fixed seed of
32 zero bytes. The mod fixture also gives a resident an explicit NPC cast.
The four final runs agree on 683 source entries and 19 classic input hashes.

| Stage | Headless | Rendered |
| --- | --- | --- |
| basic | 116 passed · `spell-presentation-headless-3f54609f798346088473119abb07341a` | 122 passed · `spell-presentation-rendered-3feac87c037d45529918dcbc3935f0c2` |
| mod-review | 185 passed · `spell-presentation-headless-dfde0e280f87418d9fa5004b1b805518` | 191 passed · `spell-presentation-rendered-f8a46e6c2a90478fa426e4e5236418c6` |

Escape during Fire Dart, Inventory during its impact, Character Sheet during
Lesser Healing and a pausing message during an NPC cast all allowed playback
to finish. No replay on close. Overlapping holds paused playback. Time, player
vitals, practice, gameplay RNG, flight state and impact age held steady.
The final stock rendered cast reached 1.637 of 1.641 seconds. During Inventory
the isolated impact bus produced 11,776 stereo frames at 48 kHz with peak
0.404 for stock and 12,800 frames with peak 0.144 for the replacement.
Both WAV files contain signal in their second halves. Physical speakers were
not assessed. The Windows root certificate warning did not affect local tests.

All roots are under `main_project/tests/.runs/`. The original reproduction
`spell-presentation-headless-352c3b1014964c10aedefd08ca13c905` failed all three player continuation checks.
`spell-presentation-headless-e7c908a4574d49c195f964dba4c7a774` exposed an unreliable fixture assumption.
Local audio can observe the end of playback before the finished signal.
The test now checks the actual cursor near clip end and retirement by both
owners. Intermediate passes `spell-presentation-headless-0f53871bba8943e1af9c80a065da7778` and
`spell-presentation-rendered-bd538c55f3234a909dfa6b1dd178323f` predate the explicit RNG and NPC
checks. Only the four final runs above count toward the 614 assertions.
After all eight children exited, exact-root cleanup removed 30 cache files
and verified 163 retained inputs, logs, captures and reports (3,007,779
logical bytes). Comprehensive qualification and Windows exports remain
deferred pending explicit authorization.

## Original delivery · 2026-12-09

**Subsequent mod review, 2026-12-09:** The user next requested a focused review
and repairs. Owner audio-target/alias validation and optional-impact eviction
are corrected; see the [new review and evidence](SPELL-PRESENTATION-MOD-SUPPORT-2026-12-09.md).
The results and freshness statements below describe the original delivery version.

User assignment: connect spell projectile/impact visuals and sounds to actual
casting/effects and the existing shared enemy-caster API. Started **11:01:11 AM
EST (UTC−05:00), December 9, 2026**, with a 2–3 hour initial estimate. Base HEAD
`3c3e686cac27da9c2812cdb7885b1f648ab3190d` was clean. Engine is Godot 4.7.2
`ed1daf0bf`; no library, native toolchain or adapter changed. Changes remain
uncommitted. [Contract](../MAGIC_SPELL_PRESENTATION_CONTRACT.md) /
[human review](MAGIC-SPELL-PRESENTATION-REVIEW-2026-12-09.md).

## Delivered boundary

`data/spell_presentation.gd` publishes `av.spells:profiles` with ordinary DATA
add/replace/top-level patch, package/captured loose precedence, cross-reference
validation and locked menu content. Five stock elemental profiles use all 90
frames in ten classic records and ten actual PCM clips. Native heights are
explicit replaceable data; archive/record/fps and sound identities are traced to
the pinned DFU source. `spell-presentation-dev/source-probe.json` records source
hashes, frame counts and container-ID versus physical-ordinal mapping. External
classic/reference/base data remain untouched.

MAGIC emits exact scoped release/committed-contact notifications; AV observes
current detached flight facts, renders depth-tested transient sprites and submits
finite audio through the existing shared local mixer. Actual health, saves,
payment, geometry and RNG remain owner-authoritative. Self healing has its cast
sound without a stock ranged explosion. Real NPC casts use the same observer.
SAVE contains no AV records; current flights reconstruct silently and only a
subsequent genuine contact produces a new impact. Blood/Flashing and audio
preferences apply through existing owners. No autonomous NPC casting or new
gameplay family is added.

## Focused verification ledger

All GUID roots below are under `main_project/tests/.runs/`; each successful
maintained launch records engine/native/content/script and selected classic
hashes at launch and verifies freshness at completion. Tests use isolated
APPDATA/LOCALAPPDATA and actual menu entry, casting coordinator, geometry, health,
CHAR and SAVE. Clinical grants, exact magnitudes, free NPC payment,10 m clinical
touch/area, lost acknowledgement and replacement sprites/audio are controlled
verification inputs, not ordinary PH behavior. No recording payload receiver is
used by these new checks.

| Check | Result / root | Limit |
| --- | --- | --- |
| Existing immediate-health headless basic | 32 passed; `magic-health-headless-2e81899609f04d5ea98b4a389445b15b` | Early integration only; four runtime files later changed, so this is superseded by real-health checks in the new fixtures |
| New headless package/accessibility/NPC integration | 168 passed; `spell-presentation-headless-fcbebdfee1b6423b8fe14b5739dd85e7` | Later fixture-only evidence additions do not change runtime |
| Same-process native flight, real NPC damage/retry | 192 passed; `spell-presentation-headless-839fb4c82ea44cd2acbac8c6074d9adc` | One later fixture-only 90 ms pre-capture step; runtime unchanged |
| Fresh-process native reader | 26 passed; same native root | No cast/impact replay, exact remaining time and new resumed impact |
| Rendered stock presentation/mixer | 97 passed; `spell-presentation-rendered-eefeba60d7584c2db2fab7a3ba9538a8` | Reviewed flight/impact captures; actual hardware listening remains human review |
| Rendered replacement media/accessibility/NPC integration | 182 passed; `spell-presentation-rendered-bba8a53ac54f41a094cce1fbcaef83f7` | Real sprites, mixer, clinical NPC damage and retry; not autonomous AI |
| Invalid publication candidates | 8 passed; `spell-presentation-headless-318c19ebd0fe4e6c8173bade32fd4916` | Invalid cadence, missing image export and missing audio route reject atomically; repaired candidate validates |
| Existing controlled casting logic compatibility | 156 passed; `magic-casting-headless-8f9865d5bd4d43849122a461e16df276` | Earlier interruption/payment/receiver seams, not new real-effect coverage |

The native run measured all five stock visual/audio preparations at 148,656µs;
1,000 warm exact-profile/current-flight queries with one real PH flight took
6,810µs total. The complete current adapter composition and real classic data
were present; a mutated detached flight projection could not edit authority.
These bounded observations are not invented frame budgets, a large-flight stress
claim or full catalog performance qualification. Resources/profile lookups are
cached per scope; current-flight reads exclude captured effect/settings trees.

Rendered Windows stock used D3D12 Forward+ on Intel UHD Graphics 630. Reviewed
`spell-flight.png` and `spell-impact.png` show a visible classic fire projectile
and its burst at the actual resolved contact; the mod captures show the authored
green replacement at the same authority points. `spell-impact-mixed.wav` records
actual mixer output, not an offline synthesis: stock 6,144 stereo frames at 48 kHz,
peak 0.405125. Live mute/unmute affected the actual spatial voice. The clinical
replacement tone separately captured 6,656 frames, peak 0.144251. All five
stock sequences and both clips per element decode through production resolvers;
this does not claim human listening acceptance of every element.

Development failures are retained and not counted as passes: a helper initially
shadowed RefCounted.reference (renamed media_ref); fixture clock checks initially
called a nonexistent calendar.snapshot, awaited only physics frames while AV
used process frames, and disabled the idle callback rather than the actual
physics driver. The corrected fixture independently checks time/pools/practice
and gameplay RNG across actual render/audio frames. Impact aging must be observed
while CORE interval eligibility remains current, before the fixture reacquires
its simulation hold. Audio expiry uses the selected actual max_seconds rather
than an assumed six seconds. Original failed GUID logs/results remain retained.
The known Windows root-certificate-store diagnostic is unrelated and not counted
as a spell failure; no script/resource errors are accepted by maintained launchers.

## Remaining gates

Human review/user acceptance remains pending. Meshes, particles, dynamic lights,
trails, additional outcome-specific effect families, complete defenses/lifetimes
and autonomous NPC spell selection remain outside this bounded slice. Parent
IMP-024/033/034/058, PH-12/27 and M3 stay open. Full source-catalog qualification,
comprehensive regression/integration/stress/performance/platform checks and every
Windows debug/release export are **deferred, awaiting explicit user instruction
and authorization**. This assignment supplied no such checkpoint authorization.

## Cleanup and completion

Compacted 14 exact owned inactive GUID roots after all launchers returned and
ordinary engine/decoder inventory was empty. Removed 152 disposable files /
2,779,771 logical bytes after verifying 138 archived unique-input members and 108
retained evidence hashes. Independent post-cleanup checks verified archives,
evidence and absent payloads. Retained 121 files / 2,476,642 logical bytes in those
roots, excluding the small shared audit; allocated storage is unmeasured. Original
failures, source/fixture identities, native/mod/settings inputs, reviewed images
and actual mixed-audio captures remain. No copied project, full build or export
was created or retained. Exact containment/no-reparse checks guarded removal;
unrelated runs, real player storage and external/reference/base data were excluded.

Audits are in `spell-presentation-dev/`: exact manifests, three plans/results,
independent cleanup-verification reports and source-freshness.json. All runtime
inputs match the final rendered stock/mod, native, invalid and casting-logic
evidence. Only the new fixture differs from earlier headless mod/native evidence
(performance/detachment and NPC cue assertions, plus the 90 ms pre-capture movement);
runtime is unchanged. The earlier 32-check integration run is not a final-version
pass. The metadata-only retention sample is 23,333,018,051 logical bytes /
173,937 files with no reparse traversal. Its eight largest older consumers remain
protected in retention.json; no historical content audit/deletion was performed.

Final local links in all 11 changed/new Markdown documents validate, and
`git diff --check` passes. A stale historical assignment link in the touched
IMP-024 note was removed while preserving its execution/acceptance evidence.
Completed **11:53:14 AM EST (UTC−05:00), December 9, 2026**; elapsed 52 minutes 3 seconds. Changes remain uncommitted for user review.
