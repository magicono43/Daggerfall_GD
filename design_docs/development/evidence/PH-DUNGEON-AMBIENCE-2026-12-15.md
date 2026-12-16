# Privateer's Hold dungeon ambience, 2026-12-15

The user requested DFU-style ambient sounds, completion of a sound already
playing when a menu pauses the game, and a mod support review. This delivers
the dungeon spot sounds of [AV-010](../../design/systems/AV/AV-010.md)
through the playable PH entry and native load.
[Program, package and loose override examples](../../../main_project/scripts/av/DUNGEON_AMBIENCE.md)
and the [shared mixer rules](../M2_LOCAL_PRESENTATION_CONTRACT.md#intermittent-dungeon-sounds)
describe the public behavior.

## Evidence for the shipped values

The pinned DFU 1.1.1 snapshot is [MIT licensed](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/LICENSE).
The implementation uses the local classic sound archive read-only. Only the
mapping and tuning ship here.

- The dungeon component in [DaggerfallUnityGame.unity](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scenes/DaggerfallUnityGame.unity)
  at lines 1344–1351 sets preset 1, waits 5 and 28, and excludes castles.
  The scene overrides the generic script defaults.
- [AmbientEffectsPlayer](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/AmbientEffectsPlayer.cs)
  at 108–152, 261–305, 399–404 and 417–435 uses an exclusive upper bound,
  strict elapsed-time comparison and uniform selection from fourteen entries.
  A busy source misses that opportunity. The new data expresses inclusive
  5–27 second waits and equal weights.
- [SoundClips](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/SoundClips.cs)
  at 106–119 and [SoundReader](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/SoundReader.cs)
  at 59–87 and 113–131 establish that 63–76 are archive record ordinals.
  The fixture checked every actual PCM clip, from 0.457 to 5.016 seconds.
- The DFU player at 195–205, 228–251 and 467–471 uses effects volume, no
  Doppler, a random sphere direction, a uniform squared radius from 100 to
  400 m², a 13 m minimum, eight times that maximum distance and 45° spread.
  Godot uses the committed camera as the centre, its own spatial panning and
  an explicit clamped inverse response. There is no exact Unity spread or
  room reverberation emulation. Loudness matching by ear remains open.

## Integration and cost

[DungeonAmbience](../../../main_project/scripts/av/dungeon_ambience.gd)
is bound by the session shell. It accepts committed LOC geometry, ignores test
rooms, verifies the live session and WORLD dungeon identity when due and
shares the existing AV listener, user mix and cinematic gain requests.
Duplicate activation preserves the countdown. One activation owns one
weighted pool, a countdown and bounded per-cue diagnostics. Local audio
owns each admitted voice and filter bus through completion or reclamation.
A geometry change or retirement releases the old state. Load starts a new
schedule with no playback history, new SAVE fields or gameplay RNG draws.

The countdown checks gates once per presentation update. Disabled and
empty programs have no recurring work. Only a due event checks the current
context and walks at most the selected list. The implementation avoids
loading all clips on entry. The first eligible request decodes a clip, then
the mixer reuses it within the locked session. The background capacity
check runs before decode. Missing media is diagnosed once per cue per
activation. No location scan, actor update, acoustic hearing event or
periodic physics query was added for the stock preset.

| Observation | Headless | Rendered |
| --- | ---: | ---: |
| 10,000 controlled waiting updates | 19.715 ms | 22.294 ms |
| First selection and submission per stock cue | 0.665–4.250 ms | 1.071–4.443 ms |
| Sum for 14 different first submissions | 31.053 ms | 32.567 ms |

These are single local observations including real resolution and admission.
An individual first use can affect that frame, especially with long mod
assets. The sum is a fixture cost across forced selections. An ordinary
frame admits at most one spot.

The required stock launch comparison used the same console engine and
stock selector. Earlier root `5953458137d3464fa44c8065a2a20bad` at
`60effe3` and the new audit at `8dc9385` differed in the input manifest only
for this feature and the inventory assertion. The counts went from
70 domains, 87 resources and 39,646 records to 70, 88 and 39,662.
The added resource contains one program and 14 spots. One profile joins
the existing profiles resource. Local validation took 19 to 43 μs, copy
361 to 570 μs and release 83 to 143 μs. Overall preparation was 8.638 and
8.743 seconds in those two runs. Single launches cannot attribute that
wall-time difference to this change.

## Mod support review

The review found that the shared mixer reclaimed the oldest background
voice regardless of the modded priority. Foreground requests now take the
lowest priority background slot first and use age to break ties. The
controlled mod raises the fire's priority and fills all 16 slots. The
ambient voice yields first, the fire yields next and another spot waits
for its next opportunity. A full mixer never evicts gameplay to start a
spot. The default background priorities are equal, preserving their
previous age ordering.

- The production [DATA adapter](../../../main_project/scripts/data/local_audio_policy.gd)
  checks path, schema, ordered ranges, weights, unique cue list, media
  types and world routing. Selected export keys use the existing narrow
  media projection. The mod adds a weighted WAV via an exact key, changes
  the pool and placement, disables one cue and supplies an unavailable
  classic ID for another. A loose file wins the two-second delay and 0.36
  gain. PH verifies all four weighted outcomes, horizontal two-metre
  placement, live volume and mute, once-only diagnostic and later success.
  A separate installed override turns off the program with fire still active.
- The isolated production registry checks two packages, missing cues, bad
  routing, absent exports and an image used as sound. The invalid candidate
  cannot publish. Each diagnostic follows the offending field through
  later patches. Explicit omission preserves unrelated contributions.
  The review checks malformed schedule and cue values, wrong paths,
  empty and disabled programs, stale tickets and detached reads.
- The first test of the guide assumed a package rescan would re-read loose
  files. The existing DATA contract snapshots them at initial intake.
  The corrected test checks both the original locked input and adoption
  of the documented override by a fresh registry. The guide explains the
  restart. No hot-reload or script capability was introduced.

## Focused checks

Windows, Godot 4.7.2, D3D12 Forward+ for rendered playback, working tree
based on `8dc9385`. Exact file, engine and source identities are in each
run's `source-identity.json`. The guarded DAGGER.SND SHA-256 is
`FBB6195BA72F9B2787B659E38AFD9ED92D95CA185916D8BDD28BA947B986F3E2`.
The [PH runner](../../../main_project/tools/verify_ph_scenery_audio.ps1)
uses disposable storage. The
[ambience fixture](../../../main_project/tests/dungeon_ambience_cases.gd)
controls presentation seeds and elapsed boundaries. Actual frames,
the real Pause and Resume controls, completion signal, shared mixer and
rendered capture check playback. The longest sampled wind clip ran 5.016
seconds. Its isolated bus returned 239,616 frames, positive energy
(61.456 summed squared stereo samples) and zero dropped frames while
paused. The countdown, random cursor and submission count stayed fixed.
No stored cue played on resume. The save writer captured during a sound.
Independent readers restored the fire and started a fresh ambient wait.
Title retirement released voices and rejected old tickets.

The initial automatic playback check incorrectly waited for physics ticks.
Multiple ticks can share a presentation frame. Waiting for presentation
frames fixed the fixture while retaining the strict threshold assertion.
Earlier reference checks caught changed scenery diagnostic wording, which
was restored. The inventory guard rejected the old counts before the
reviewed update. These failed attempts are excluded from passing counts.
The headless ambience run preceded the priority change. The later
headless saturation fixture covers that branch and the rendered ambience
run covers the finished mixer. Subsequent fixture-only edits isolated the
legacy fire measurement, checked disabled ambience and extended DATA tests.
They leave the earlier playback and save observations applicable.

Use `verify_ph_scenery_audio.ps1 -Mode <mode> -Stage <stage>` in
`main_project/tools`. Each PH identifier below completes
`main_project/tests/.checks/ph-scenery-audio-<mode>-<stage>-<identifier>`.
Restore counts are writer then reader. The two stock launch identifiers
use `main_project/tests/.runs/launch-audit-headless-<identifier>` with
`profile_launch.ps1 -Mode headless -Stage stock`. Each report records
the actual stage. Headless runs logged the known host certificate-store
warning. No application script errors appeared in the passing results.

| Mode and stage | Run identifier | Passing assertions or issue |
| --- | --- | --- |
| headless-references | `7ca73586aca8417d8e038b5432d7afe9` | Initial diagnostic wording failure |
| headless-references | `71079136e80548e492dc0a621a84f3bb` | 30 |
| headless launch stock | `feedf58b6db640128fa99fb147c78d47` | Old inventory rejected |
| headless-ambience | `e3cd7e12cd2a49978322948eb236138f` | Physics wait failed |
| headless-ambience | `f9200fad4b6b42dc8ea65a891f5354e4` | 127 |
| headless-ambience-mod | `e52df38b141042f784fcecd5fa02bbc8` | 30 |
| headless-references | `def28129620b4a45926144d370ff622c` | 54 |
| headless-ambience-mod | `049ee7442736417db7235ba519aacd3e` | 43 |
| rendered-ambience | `b56d19db34a94e14bd3b61291a0e2e04` | 128 |
| headless-mod | `8220d713c2b343f9b3a16a90bcf0760c` | 29 |
| headless launch stock | `4e26deae94cd4bbcadc11e9b1a410fa8` | 11 |
| headless-restore | `8ea5b071130644a1b03276b4abb3e6b5` | 28 + 27 |
| rendered-ambience-mod | `324f8ea02fc94724912bc5b3c8e06b5e` | 43 |
| rendered-restore | `8a67ed44a99f4c6da6015311b42ab26c` | 28 + 28 |
| headless-references | `00c1c99aed054c6798d740718299a8aa` | Late loose edit test failed |
| headless-references | `ea3aee3e008b4e6aacb6a6c345741b8f` | 60 |
| headless-stock | `03e8d1f06143411aa18783e3dea30fb8` | 95 |
| rendered-stock | `a67d6c128fb3482585925eef364edf43` | 111 |

The stock runner compacted its disposable inputs. After child exit the
18 exact roots retained 340 files, 13,359,162 logical bytes of reports,
logs and fixture inputs. Cleanup removed 34 remaining reproducible cache
files after containment and activity checks, then verified the hashes of
the retained files. No older roots were cleaned.

## Open scope

Privateer's Hold supplies a real dungeon context. No castle-block provider
was inferred from the dungeon name. DFU castle suppression, exteriors,
weather, water, cemetery effects, travel and layer transitions need their
respective contexts. Request arbitration was exercised through AV. A real
movie transition and subjective listening remain unverified. Parent
IMP-024 and IMP-035, joint AV and SAVE, PH and milestone acceptance remain
open. Comprehensive verification and Windows debug and release exports
are deferred pending explicit authorization.
