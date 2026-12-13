# PH-19 — Positional torch and fire audio

Bounded contribution to [IMP-035](../tasks/IMP-035.md) and
[IMP-024](../tasks/IMP-024.md), through the ordinary **Explore Privateer's Hold**
route. The [local presentation contract](../M2_LOCAL_PRESENTATION_CONTRACT.md#fixed-dungeon-scenery-loops)
describes the LOC/AV handoff. PH-19 and both parent tasks retain their broader
acceptance gates.

## DFU and source observations

In the pinned DFU 1.1.1 snapshot, [RDBLayout](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs)
branches separately for light records and flats. `AddFlat` positions an
ordinary billboard or a replacement object from the RDB record. `IsTorchFlat`
selects archive 210 records **0, 1, 6, 16, 17, 18, 19, 20**.
`AddTorchAudioSource` configures a spatial looping `Burning` clip, disables
Doppler, sets linear rolloff and five Unity metres of range, and assigns a
nominal source gain of 0.7.
[DaggerfallAudioSource.Apply and FixedUpdate](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallAudioSource.cs)
start awake with the looping preset, enable/disable the source by distance
to the player object, and set its effective source volume from the live
`Settings.SoundVolume` during setup and range checks. This overwrites the
nominal 0.7. The preset has no random play branch for fires. The code trace
does not establish Unity re-enable cursor behavior or original executable
parity.

[`SoundClips.Burning`](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/SoundClips.cs)
passes physical ordinal 420 to
[SoundReader.GetAudioClip](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/SoundReader.cs),
which checks for replacement media and otherwise decodes the sound archive.
The pinned external `DAGGER.SND` has numeric ID 242 at ordinal 420,
27,476 samples, 11,025 Hz mono PCM, and a duration of about 2.49 seconds.
The complete PH layout has **53** selected flats, by texture record
`0:3, 1:3, 6:13, 16:3, 17:10, 18:10, 19:6, 20:5`. The main block
contributes 41 and its northern occurrence contributes 12. The
[read-only PH observer](../../../main_project/tools/observe_privateers_hold.py)
independently read the five selected RDB payloads from the pinned source.
The nearest opening source is `placement-00001/record-00282`, archive
210 record 1, at Godot coordinates `(16.15, 0.675, -42.15)` metres.
The 71 separate light records play no audio through this mapping.

DFU behavior is source-reference evidence under its
[license](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/LICENSE).
The implementation is project-authored GDScript and DATA and plays the
user's external classic audio through the established decoder.

## Delivery decisions

- Stock world gain is 0.7 times the live local effects mix, with full gain to
  1 metre and linear fade to zero at 5 metres. The actual camera supplies
  both distance and stereo localization. Doppler remains disabled. Existing
  opt-in muffling applies according to the selected world profile and current
  LOC obstruction support, with distance-only recovery. AV supplies no
  gameplay hearing input.
- DATA ships one selector per matching flat. Mods can add other selectors,
  assign classic or exact media, silence fixtures, and tune world profiles.
  The effective LOC anchor follows the committed authored or classic
  placement. AV holds only fixed points from the current dungeon
  activation. Dynamic emitter attachment and moveable or extinguishable
  fixture state have no owner in this contribution.
- One capture of the committed flat projections configures a local 3D grid.
  Each occupied cell stores its emitters, with the widest configured range
  as cell width. AV checks at most 27 neighboring cells ten times per
  second, then admits at most four fixtures within the existing 16-voice
  budget. Existing foreground cue priority and equal-priority behavior
  apply among foreground cues. Stock fixture slots yield to any foreground
  admission when the budget is full. Nearby loops have independent
  cursors and use the shared decoded clip cache.
- LOC owns placement identities and anchor validity. AV holds the index to
  find eligible loops, current voices and their buses for playback, and
  scoped failures to avoid repeated reads of absent immutable media.
  Leaving hearing range retires a voice. Re-entering starts a new loop.
  Simulation holds pause existing voices and defer admissions. Replacing
  or retiring the activation releases the index, voices and diagnostics.
  Save and load use existing LOC/CORE flows; loop selection and phase
  are derived afresh from the restored layout and listener.

## Focused verification

Use [verify_ph_scenery_audio.ps1](../../../main_project/tools/verify_ph_scenery_audio.ps1)
with `-Mode headless -Stage stock`, `-Mode rendered -Stage stock`,
`-Mode headless -Stage mod`, or `-Mode headless -Stage restore`. The
wrapper launches one selectable course with isolated storage and pinned
classic source identities. The stock fixture exercises ordinary walking
at the opening, a listener turn in rendered mode, and controlled near/far
selection and voice contention. The mod fixture supplies an exact WAV
replacement, loose silence and tuning, and a missing optional classic ID.
The restore course selects the same native save in a new process.

| Run under `main_project/tests/.checks/` | Result |
| --- | --- |
| `ph-scenery-audio-20261213-source/source.json` | Independent inventory of the five pinned RDB occurrences. |
| `ph-scenery-audio-20261213-headless-a/result.json` | 33 passed. Actual opening source and linear gain, ordinary movement, pause/resume, range, budget reclaim and teardown. |
| `ph-scenery-audio-rendered-stock-0ae362a2e3c84c0b98a21d93a241ef84/stock-result.json` | 36 passed on Windows D3D12. A 180° listener turn reversed the dominant channel of the real fire loop. Live gain and mute applied to the same voice. |
| `ph-scenery-audio-headless-mod-5c190c262ec54e3f957997885830e576/result.json` | 22 passed. The selected package's WAV loops, loose overrides silence three flats and tune gain/range, and an absent optional sound yields one scoped diagnosis. |
| `ph-scenery-audio-headless-restore-353c6c60032145abb44ab332710980b0/{writer,reader}-result.json` | 22 writer and 21 independent reader assertions passed. The opening fire becomes audible again using the saved location and new activation. |

These runs used Godot 4.7.2 with the full ordinary startup adapter composition
and PH content profile. The launcher records file hashes for the affected
runtime, fixture and classic inputs. The initial headless stock run preceded
the launcher. The stock setup and mod branches retained their observed
behavior after the fixture gained writer/reader dispatch, with no production
changes between the runs. Headless runs recorded the host certificate-store
diagnostic without affecting local media or the results.

The stock fixture sampled **one candidate per check** beside the opening fire
and **zero** at a distant idle point, against 53 indexed placements. It
observed one active voice and successful foreground reclaim at the shared
voice limit. Rendered 48 kHz mean-square channel energy was
`(0.000114, 0.000453)` at the initial view and `(0.000297, 0.000075)`
after turning. The muted sample measured zero on both channels. Work counts
exclude the one-time binding pass, deferred first-use decoding of the
27,476-sample clip, and regular local-audio work for admitted voices.
First-use latency and densely overlapping modded ranges were unmeasured.

The focused roots retain reports, input identities and the mod/native save
inputs. The rendered check's seven reproducible shader-cache files
(862,988 logical bytes) were removed after the child exited. No project
copy, full build or export was produced.

## Open scope

Human speaker/headphone and whole-route mix review remain open. The bounded
fixture work leaves the existing lighting, carried lights, fuel, music and
broader ambient programs for their owning assignments. Full PH-19, IMP-024,
IMP-035 and milestone comparison, combined qualification and Windows exports
remain deferred pending explicit authorization.
