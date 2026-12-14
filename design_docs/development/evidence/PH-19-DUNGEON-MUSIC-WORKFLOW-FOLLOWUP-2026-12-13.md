# PH-19 dungeon music follow-up, 2026-12-13

Targeted repair on `39a687a` after the [music delivery](PH-19-DUNGEON-MUSIC-2026-12-13.md).
Windows, PowerShell 7.6.9, official Godot 4.7.2 `ed1daf0bf`, pinned ARENA2.
Each run below uses disposable storage. See source-identity.json in each
root for working inputs over HEAD. Launch and setup roots are relative to
`main_project/tests/.runs/`, music roots to `main_project/tests/.checks/`.

## 1. Startup reuse

The ordinary launch worker requests reuse only on the first candidate.
The retained headless stock report in
`launch-audit-headless-52d3a898fcb248b988d1bba15b75e8f2` matched all
listed checkout hashes before repair. Ten checks passed despite empty
metrics. The offline publication reader rejected the observation as incomplete.
Both typed contributions were uncached. DATA preparation took 7,751,660 µs
once with disk reads and writes disabled. This is diagnostic evidence only.

Only classic_access and layout_inputs changed among the ten scripts.
The new optional archive access and site lookup leave row generation intact.
Headless baselines `launch-audit-headless-358b7d7b11d6421f962e0d06ac328856`
passed 36 checks before the pin edit. Fresh typed and byte-only paths agreed
on ordered publication, provenance, SAVE projections, indexes, override and
rollback behavior. The observed source tokens matched independent hashes of
the sorted source JSON and each existing encoder digest. Both packets decoded
equal and matched their old lengths and SHA-256 pins.

| Domain | Rows | Encoder digest | Packet bytes | Packet SHA-256 |
| --- | ---: | --- | ---: | --- |
| Geography | 15,325 | `479d24d8f75778bfe2f4d75bda30556b22f3bdb1e4758d8efad3c3c3537b553f` | 23,931,464 | `d22a2a49a18482fa45164e075c3534bc392d70251343af1b6ed42102a906f16a` |
| Layout | 16,546 | `5c91b79e56a64cb298005fc4022803462de5aa7c28e32d584e0833a87cc2e912` | 39,703,376 | `0d2d1193886d5c209bd2e9a884f9132ad75044224a5264c74480c3111d801623` |

Recomputed the ordered LF-normalized script digest as
`16a8559823f2cfe95c859ea06f271f5371a6bb1a043cfcbbc80efa77cbcb450a`.
Only this pin changed. No packet, edition, engine or trust check changed.

Headless cache `launch-audit-headless-cd16a4577afb46f0a910a626468555fa`
passed 15/14/14/14 checks across seed, hit, fault and recovery. Both hits,
changed-source rejection, independent layout reuse during geography corruption,
failed write, successful repair, current package and loose provenance all held.

Rendered timing with capture in
`launch-audit-rendered-e47f01783b674dc5b28cc848b8d42001` passed
21/18/18/21 checks. Retain the four profiles and raw data as launch baselines.
Each row is one process. Engine offsets and DATA preparation are in seconds.
Wall markers are separate, polled every 50 ms.

| Stage | Both hit | DATA | Menu | First PH draw | Wall menu / PH (ms) |
| --- | --- | ---: | ---: | ---: | ---: |
| fresh | no | 8.781 | 22.929 | 27.933 | 23002 / 28041 |
| saved | yes | 6.417 | 11.469 | 14.954 | 11547 / 15034 |
| saved-miss | no | 9.760 | 14.817 | 18.302 | 14878 / 18367 |
| setup-hit | yes | 6.050 | 20.020 | 23.516 | 20084 / 23568 |

Only saved versus saved-miss compares direct menu on this build. Both
published 70 domains, 87 resources and 39,641 records, reached playable PH
and released the session. Reuse saved 3.343 s in DATA (34%), 3.348 s to
menu and 3.348 s to first PH draw. Play to draw itself was 3.358 vs
3.351 s. Both miss packets were written, including 752 ms waiting on
geography. This estimates reuse under these I/O conditions, with no claim
of a cross-build delta or statistical precision.

## 2. Shared reference cases

The headless setup checks used the real composition.

- `setup-preparation-headless-af1d1900ebc647f49fb8f73b4017d46f` isolated
  music before repair. Only the rejection failed. Both inputs were valid.
- `setup-preparation-headless-1adbee28463040518a3a2520d02cbcb8` passed all
  11 checks with `-Stage music-projection`. The detached tracks field contains
  a well-formed missing ID. Full and selected diagnostics agree on the
  referring record, probe.music, tracks.json and the field token. Both input
  copies stay intact, invalid lookup closes and valid lookup recovers.
- `setup-preparation-headless-6093bc8d751e445892326ce621a961c2` passed
  `-Stage projections`. The 33 shared assertions plus 4 per adapter × 15
  and 6 additional music assertions total 99. The callable table supplies all faults.

## 3. Continuity, recovery and measured mute

CORE readiness and LOC commitment wake the requester. The first selected track
costs one policy lookup and, for classic selection, one uncached site read.
At saturation the previous early return blocked even an existing ID. The new
order selects once, checks at most three live voices, then limits allocations.
A waiting track ID survives redundant wakes until retirement of a voice or
collection of an obsolete worker. A replacement context or session retirement
drops it. AV uses the current fade envelope without a seek. No idle polling,
extra worker, preference, history or SAVE field was added.

Whole-resource replacement is the only operation able to remove a default.
DATA refers to that source on the resource across subsequent adds or patches.
The music validator uses it only if the final playlist set lacks the default.
No extra per-row scan or new durable record. Controlled packages use real
ordered MOD discovery and the DATA registry, independent of PH assembly.

The following checks ran under `verify_ph_dungeon_music.ps1`. Initial
`headless-references-ce4a114697c849e59c28228d73c5a5f7` lacked the declared
media adapter and used an uninitialized capture. Discard that fixture result.
After fixing setup, empty samples were supplied to the measurement directly.
`headless-references-2d1ebe10061d4877af2cc770b8dcb978` showed both false
silence and an unattributed, non-omittable rejection. The repaired
`headless-references-d934d55f9d7c4581847bb31ce41341c2` passed 14 checks,
including exact A/remove.json token, explicit omission retaining B, stale
rejection and later repair by C before publication.

Rendered rapid `183ae2a3ed534254a6491f16339d5db3` reproduced C remaining
active over A. The first repair run `3926eaa6cb654f4f847bdd5f61f88786`
reached a nondeterministic retirement precondition. Use a guaranteed distinct
song there. `c24896b124c74d7e828bcd7a6a329338` passed 20 checks. Five-second
fades advanced by exact one-second steps left A at 0.64 gain on return,
with the same ID, advancing real cursor and only three admissions. A new
fourth song waited without reroll. Fulfillment, supersession and retirement
released the selection. Context changes here are controlled.

Music run names below and above all use prefix `ph-dungeon-music-`
and mode-stage-ID, including `rendered-rapid-` for the three rapid IDs.

| Course | ID | Checks | Result |
| --- | --- | ---: | --- |
| headless-stock | af0f989da97148578db088efb3b68c4b | 55 | All stock conversions, play, pause, movement, cancelled return and cleanup |
| rendered-mod | 8f30fa9375fc4cf5a4abe1225014de9a | 27 | Loose shuffle, WAV/Ogg, MIDI, deferred, obsolete worker, retarget, loop and stale callbacks |
| rendered-stock | a839452c60204022999e8a4e5e2b49ba | 59 | Fresh 48 kHz windows of 11,264 frames each, mean square 3.00725e-6 then zero. Same advancing muted voice and restored gain |
| rendered-fallback | 2f94ec3afe3747cc982a94ac677cf0a8 | 22 | Recorded fallback, no retry, silence and replacement session |
| rendered-restore | ecef4be4fbad4394a5026a0005932f5f | 28 + 20 | Actual Settings failure and retry, separate reader, 35% unmuted, WORLD selects PH anew on first attempt |

## 4. Playback cost plan

A real stock entry schedules one worker. Measure CORE ready through handled
movement and first nonzero isolated mix without preconverting songs. Separate
the cold application bank from a repeat, cancellation and teardown. The main
thread feeds 48,000 stereo frames per second per active MIDI voice through
blocks of at most 1,024. Compare one to three voices in the same PH scene
with matched score, bank and pacing, then pause, mute and retire. Compare
private bytes at stable points with no claim that all memory belongs to AV.
A large supported replacement can multiply detached event copies before
dispatch. Compare the actual caller with the complete diagnostic read.
Consider direct stereo transfer against the frame loop, and a detached
playback subset against copying metadata. Sharing a mutable synth, adding
workers or retaining preloaded scores would change lifetime and cancellation
costs. Keep those out unless the measured need warrants them.

### Measurements and decisions

Rendered Forward+ D3D12, Intel UHD 630, 60 FPS cap, 48 kHz mixer.
Synchronous fixture setup uses the real menu and providers and bypasses
the ordinary launch worker. Keep it separate from §1. Measure the first
observed nonzero sample on an isolated music bus at post-draw resolution.
It is not hardware output latency. Movement is the first measured pose
change after a W event through the viewport while the preparation thread
is alive. No score conversion precedes the first Explore. Repeat uses a new
session and synth with the application bank already validated. HMI is
read again. Only the OS file cache is uncontrolled.

The worker previously constructed per-track and merged HMI metadata,
duplicated the complete decoded object and copied it out again before
validating the SMF. Isolated after the entry course, the old full conversion
and projection medians were 251.278 and 42.213 ms respectively (3 reads).
The new playback conversion median was 110.464 ms (3), preserving the
45,225-byte SMF `2596b4a233576c3f0cd42ec63bf72500d5fa49b0b50e2b2b9482e98983cbdb71`.
It shares validation and encoding, skips the extra catalog and retains SMF
validation and bank checks. No persistent score cache, worker concurrency
or additional native dependency. Full inspection still builds the timeline.

The rendered replacement case uses a generated 65,562-byte SMF 0 with
16,385 events, 96 PPQ, SHA-256
`ff879bb0ec090e351cb791d095a8cfbaefdf56d8df11037522cf1e2fc743c415`.
Full validation and export caching occur at setup (17.094 / 17.035 s).
A committed playback lookup now detaches only bytes, duration and required
presets plus existing identities. Across 9 reads each, median playback
lookup went from 19,597 to 131 µs, release from 8,466 to 7 µs. The
post-change general read still returns all events (median 19,472 µs).
One real dispatch fell from 24.125 to 0.214 ms. Worker times were
42.972 / 44.014 ms, final admissions 3.514 / 3.128 ms, nonzero output
11,776 / 10,752 frames, zero skips. No speed threshold is asserted.

FluidSynth still renders identical interleaved float32 samples in the
pinned native extension. The new transfer replaces the per-frame GDScript
loop with a checked bulk stereo copy. The same-build headless control
interleaved 240 blocks of 800 frames per path with independent matching
synths. The old render and conversion took 41.616 ms, direct 28.090 ms
(32.5% less). All 192,000 frames matched. Independent 1, 513, 1,024
and 48,000-frame comparisons covered event bytes, end and cursor too.
This isolates transfer and synthesis, excluding engine queue submission.

### Stock entry results

All times in ms from CORE ready unless marked duration. One observation
per row. Draw intervals count successive post-draw samples until 250 ms
after first sound. The first draw offset is separate.

| Run | Key / movement | First draw | Request / worker / admission durations | First mix | Draws / over 33 ms / worst | Return to title duration |
| --- | --- | ---: | --- | ---: | --- | ---: |
| Before first | 115 / 192 | 130 | 0.34 / 957 / 2.74 | 1,044 | 68 / 1 / 62 | 181 |
| Before repeat | 50 / 120 | 60 | 0.21 / 555 / 2.77 | 640 | 47 / 1 / 60 | 178 |
| After first | 183 / 235 | 188 | 0.23 / 735 / 1.84 | 858 | 55 / 1 / 47 | 187 |
| After repeat | 78 / 161 | 88 | 0.22 / 427 / 1.99 | 507 | 34 / 2 / 73 | 177 |
| Retest first | 217 / 293 | 236 | 3.31 / 964 / 6.64 | 1,079 | 58 / 4 / 82 | 216 |
| Retest repeat | 66 / 143 | 78 | 0.23 / 351 / 1.89 | 423 | 33 / 2 / 65 | 191 |

All moved during preparation with zero skips. An extra entry tested the
variation. Setup alone was 13.36 / 13.47 / 22.60 s. Key injection moved
later with first draw. Key to movement was 77 / 52 / 76 ms cold and
70 / 83 / 77 ms on repeat. No consistent cold or input speedup. The
repeat mix improved by 133–217 ms. Watch long first draws and the 82 ms
outlier. Workers still own pending inputs until join. A third entry per
run cancelled before admission in 29 / 28 / 28 µs, taking 546 / 361 /
344 ms through release. A superseding new voice can wait that long.
No extra voice started. The requester remains event-driven.

### Concurrent playback

Three controlled logical targets use the same classic DUNGEON.HMI reader,
GeneralUser GS 2.0.3 warm, real PH held in place, interrupted five-second
fades. An initial music-only hold gives the same-room zero-voice control.
The opt-in pump observer excludes admission. Each voice count used 60
post-draw intervals. The fixture checked live gains and the same bank and
classic ID throughout. No skips in these completed samples. Report both
optimized runs because the first took longer at three voices.

| Voices | Build | Pump calls | Frames submitted | Pump total / worst call (ms) | Window / worst draw (ms) | Output frames / mean square |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | Before | 60 | 48,128 | 9.840 / .511 | 1000 / 23.8 | 48,640 / 2.06e-4 |
| 2 | Before | 120 | 95,232 | 16.731 / .203 | 1000 / 17.5 | 48,128 / 2.47e-4 |
| 3 | Before | 180 | 142,848 | 24.636 / .225 | 1000 / 17.5 | 47,616 / 1.07e-4 |
| 1 | After | 60 | 47,616 | 9.777 / .336 | 1000 / 24.4 | 47,104 / 2.00e-4 |
| 2 | After | 120 | 96,256 | 15.556 / .367 | 1012 / 24.3 | 48,128 / 2.32e-4 |
| 3 | After | 180 | 155,136 | 27.559 / .908 | 1086 / 33.4 | 51,712 / 1.27e-4 |
| 1 | Retest | 60 | 47,616 | 8.058 / .378 | 1002 / 19.6 | 47,616 / 2.05e-4 |
| 2 | Retest | 120 | 96,256 | 13.222 / .251 | 1004 / 22.2 | 48,128 / 2.43e-4 |
| 3 | Retest | 180 | 144,384 | 18.035 / .341 | 1000 / 23.5 | 48,128 / 1.32e-4 |

Three-voice cost per 1,000 submitted frames was 172 / 178 / 125 µs.
The isolated transfer advantage is clearer than end-to-end gains. Only the
first optimized triple had an interval over 33 ms in these windows.
A separate retest stopped on **four skips** by the end of voice one.
No measured interval in that window exceeded 28.3 ms. The next run
sampled counters at admission, after warmup and after the window. All
were zero. The failed run remains unresolved. Do not infer its cause or
guarantee dropout-free playback.

Over 24 draws with three muted voices the pump still submitted 58,368 /
64,512 / 58,368 frames and the bus returned exact zero. Pause and settled
title each had 24 draws with zero calls, zero submissions and nonempty
silent captures. The observed generator capacity was 16,383 frames.

| Windows process private bytes | Before | After | Retest |
| --- | ---: | ---: | ---: |
| Title before | 1764560896 | 1735344128 | 1756889088 |
| Room before | 2212843520 | 2217353216 | 2204114944 |
| One | 2321248256 | 2302013440 | 2288881664 |
| Two | 2372395008 | 2352844800 | 2339581952 |
| Three | 2420609024 | 2399535104 | 2386235392 |
| Room after | 2234613760 | 2213752832 | 2203209728 |
| Title after | 2234671104 | 2213752832 | 2203357184 |

Native memory samples are process-wide snapshots, not exact allocation
peaks. Three bank vectors alone are estimated at 3 × 32,319,396 bytes,
excluding application storage and synth internals. The room returned near
baseline. Title includes retained room and engine allocations. Synchronous
three-voice retirement took 22.2 / 35.8 / 25.7 ms, mixer settlement included
44.6 / 63.6 / 40.7 ms. This can hitch. Keep synchronous disposal for now.
Asynchronous destruction would extend bank lifetimes, require another
release queue or compete with the one preparation worker, and change when
a new voice can use a slot. No added lifetime or bigger audio buffer to
mask a single unlocalized skip observation.

### Playback ledger

All IDs here use `ph-dungeon-music-<mode>-<stage>-<ID>`. Rendered unless
marked headless. The application bank SHA-256 begins `9575028c`, classic
MIDI.BSA `bfb1366f`. The Windows adapter changed from `da957edc` to
`ede0af31` via `build_media.ps1` with the existing checked Zig 0.13.0
and dependency pins. The ignored local DLL is rebuilt. Other installations
need that build too. See each manifest for full hashes.

| Stage | ID | Scope |
| --- | --- | --- |
| entry | b85b8c3f4c884316afe4f0a07b79fbf2 | 31 checks, initial baseline before clearing capture again at readiness |
| voices | ae625095a8db495ab85b3591b5898c25 | 48, exploratory process sampling, replaced by existing native memory call |
| replacement | da27ba9378ae4e0eb3a693349c9085fe | 9, before |
| entry | 482e33539d754defa5f0d54666816d2a | 34, before including post-entry isolated conversion |
| voices | 3ffb465853b84aeda41a88b03e79cd26 | 48, before |
| headless buffer | 4766433be4034e36b350e7619627e2b5 | 13, direct stereo smoke |
| replacement | e5caca4d4cf84d49a94bfe8f43bd73fe | Failed mutation isolation. Explicit array copies replaced the borrowed byte array |
| replacement | 3722f0ecdbf5432789483ca7562d9567 | 12, detached playback, events absent, bank and output |
| entry | 7f6402affbf94a5f93e7c58bd95d4ef4 | 34, after |
| voices | bf916580d8f04c94b7db860a658b99b5 | 48, after |
| headless buffer | 1d78737de067422cba88bfe8f3ea4037 | 14, matched transfer |
| entry | 7a4f40dce1a941db9d8a50236db4435c | 34, variation check |
| voices | 43071a37be89493296b09357613cab60 | Failed skip assertion, incomplete overlap |
| voices | 8e1eb30fb9b647e1979d4416f7b2bda5 | 48, added skip sampling before and after warmup |
| headless stock | a4f4bea4147a49faa463f1a860de7b60 | 71, all 15 SMF and provenance pairs |
| stock | 06e363a18a934d0a9c53b073424ebdab | 75, audible 2.15743e-6 and mute zero, each 11,264 frames |
| mod | c495a5aef69347fe8377c4704b116d3a | 28, replacement MIDI, crossfade, cancellation and loop |
| restore | a45e2afbf038483c8bc2d2ac8234ee69 | 29 + 21, new writer and separate reader, no skips |
| headless invalid | b668d8e98aa24063a8f2ee71824778e8 | 3, invalid WAV still blocks configuration and lookup |
| fallback | 339b8eec28874bcabb2c47f54fedf269 | 22, wrong-type bank, WAV fallback and new session |

The optimized MIDI and native paths warranted the new stock, mod and restore
checks. The later buffer comparison and extra skip observations affect only
their selected tests. Rapid uses recorded voices and the unchanged requester
and recording implementation. Reuse its final run and the focused missing
default checks. No later edit changed a generator input, stock row, selected
reference algorithm or playlist index. The projection course's default
stock case uses add and normal reference checks. The later replacement
attribution is covered by the separate real MOD and DATA test.

## 5. Stock guards

Headless `profile_launch.ps1 -Stage stock` passed 11 assertions in
`launch-audit-headless-42530b8d4b764f458e784794d1412974`. The qualified
source configuration reported the §1 digest, both cold misses and successful
writes. Offline `show_publication.ps1 -AsObject` read both booleans, 70
domains, 87 resources, 39,641 records and 8,478,812 µs DATA preparation.
The fixture uses the digest already computed for eligibility, without
another source walk. The launcher includes the shared fault table in its
input manifest. The routine check compares 15 keys and adapter declarations
without applying faults or revalidating the catalog.

Headless compatibility passed 21 assertions in
`launch-audit-headless-a6bf868c55e84585b6616be97bee9de6`. Controlled
inputs accepted cold misses and an unsupported configuration, distinguished
absent measurements from a stale pin and reported both uncovered
`av.dungeon-music` and stale `obsolete.domain` despite equal counts.
Existing MAGIC compilation and equal-total resource rename checks passed.
No trust anchor or coverage expectation is rewritten automatically.

The diagnostic exposure kept the same eligibility predicate. All ten
generator hashes still matched §1. Its hit, corruption, write recovery
and timing reports describe that earlier qualified build. Later playback
changes can affect first play, so no cross-build launch delta is inferred.
Final caller review found that setup and Content Diagnostics display
`issue.source`. The missing-default branch now names the package and file
there as well as in the structured provider. Headless references
`ph-dungeon-music-headless-references-c78b7796db994cca9aa152b1f27322fb`
passed 15 checks including this visible value. This last change affects
only an absent default, outside stock, valid overrides and playback.

## Retention and open checks

The [run ledger](../../../main_project/tests/.checks/ph19-music-followup-20261213-1955/runs.json)
lists all 40 exact owned roots, commands and launcher exits, including
reproducers and failed attempts. The [retention record](../../../main_project/tests/.checks/ph19-music-followup-20261213-1955/retention.json)
includes two launcher compactions. After process exit and path, activity
and reparse checks, 521 disposable files (406,025,192 logical bytes)
were removed across these roots. Archives preserve 360 input files.
Reports, logs, profiles and provenance remain. The 40 roots retain
15,826,256 logical bytes and no copied builds. No global scan. The Windows
certificate-store warning appeared in headless logs. It did not block
these offline checks.

Listen on first Explore, move immediately, mute and unmute, pause and resume,
then return to title and load a native save. Check for dropouts, restarts,
abrupt gain changes or delays. Physical listening and real cross-setting
travel stay open. No expanded environments or settings. Parent IMP-035,
remaining PH-19 and milestone acceptance remain open. Comprehensive
verification and Windows debug and release exports are deferred, awaiting
explicit user instruction and authorization.
