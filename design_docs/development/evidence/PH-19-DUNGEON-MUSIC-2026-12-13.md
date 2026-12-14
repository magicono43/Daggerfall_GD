# PH-19 dungeon music, 2026-12-13

The user authorized dungeon music as a bounded contribution to [IMP-035](../tasks/IMP-035.md).
Ordinary **Explore Privateer's Hold** and native load use the committed WORLD
dungeon site after CORE exposes the playable session and LOC has committed
geometry. This exercises the existing IMP-008 media backend through a real
requester. The [dungeon music contract](../../../main_project/scripts/av/DUNGEON_MUSIC.md)
documents code ownership, mod authoring and the DFU/ARENA2 source mapping.

## Decisions and lifetime

- The classic General MIDI pool follows the order in DFU 1.1.1
  `SongManager._dungeonSongs`. The stock selector uses the first `DFRandom`
  result for the dungeon header field and region byte. Independent reads of
  pinned MAPS.BSA give PH's field 30, region 17, seed 4382 and draw 24690.
  The resulting track is `DUNGEON.HMI`, MIDI.BSA ordinal 55. DFU is an
  MIT-licensed source reference and the selected classic installation supplies
  the score. No score bytes were added to the project.
- [AV-011](../../design/systems/AV/AV-011.md) governs transitions and continuation.
  The stock blend is linear over 0.6 seconds. Identical tracks continue,
  including same-playlist site changes. Stock/fixed MIDI whole-score boundaries
  and finite recording or shuffled-MIDI endings provide selection opportunities.
  Validated DATA contributions can replace ordered tracks, selection policy,
  site mapping, seed, cue boundary, blend and fallback. The installed media
  winner chooses MIDI or recorded audio under [AV-012](../../design/systems/AV/AV-012.md).
- AV retains a current context, up to three scoped voices and one MIDI preparation.
  The worker prepares detached inputs and releases them on join. The requester
  accepts an exact live result or discards it when the site or session changes.
  A terminal belongs to the original playback ID and attempt. An eligible
  retained voice, a declared fallback or diagnosed silence handles failure.
- Music volume defaults to 70%. Music mute is independent of sound effects and
  preserves the score cursor. Covered CORE operations, focus and pausing windows
  suspend the score. Ground and attack-recovery simulation holds allow
  continuity. SAVE holds current gameplay owner state. The mix and bank are
  application settings, and restored context selects a fresh score.

## Focused verification

Windows Godot 4.7.2 stable, Forward+ D3D12 for rendered runs. The
[focused launcher](../../../main_project/tools/verify_ph_dungeon_music.ps1) uses
the real stock menu and disposable fixture roots. Input, source, dependency and
engine identities are in each run's `source-identity.json`.

| Course | Result and scope |
| --- | --- |
| Headless stock | 55 assertions. Independent PH seed and playlist order, all 15 classic inputs, ordinary movement, pause, cancelled return and title cleanup. [Report](../../../main_project/tests/.checks/ph-dungeon-music-headless-stock-c22d9b5649a24299a1c319158cf6fe0b/stock-result.json) |
| Rendered stock | 57 assertions. All 15 ordered HMI names resolved and converted. Actual rendered production MIDI reached an isolated 48 kHz mixer bus, with mean-square energy about 3.09 × 10⁻⁶ and exact zero under mute. Cursor and playback identity survived pause, movement and cancelled return. Title retired playback. [Report](../../../main_project/tests/.checks/ph-dungeon-music-rendered-stock-3b7c91a1990c4d23b820495e29516267/stock-result.json) |
| Rendered mod | 27 assertions. Loose shuffle, WAV override of a classic song, Ogg addition, MIDI site theme, recorded playback with a broken bank, real recording ending and fixed MIDI loop boundary. Controlled context changes exercised deferred selection cancellation, obsolete worker release, overlapped cross-backend fade, retargeting and late or duplicate events. [Report](../../../main_project/tests/.checks/ph-dungeon-music-rendered-mod-a7618483348d40e7a66e7ce8981956db/mod-result.json) |
| Rendered native restore | Writer 28 and separate reader 20 assertions. The actual Settings slider and mute changed the live voice. An injected settings-stage failure preserved the prior persisted value. Stock Retry Save succeeded. The writer published a real slot and the fresh reader restored settings at 35% and rebuilt PH MIDI through the stock Load Game path. [Writer](../../../main_project/tests/.checks/ph-dungeon-music-rendered-restore-247e12e12719477394c693a966daff80/writer-result.json), [reader](../../../main_project/tests/.checks/ph-dungeon-music-rendered-restore-247e12e12719477394c693a966daff80/reader-result.json) |
| Rendered recovery and replacement session | 22 assertions. A bank reference to the wrong export type selected the authored WAV fallback. Its natural ending continued the fallback without retrying MIDI. A distinct controlled context with no eligible voice reached diagnosed silence and preserved gameplay readiness. Returning to title and choosing Explore again created a fresh playback scope within the same process. [Report](../../../main_project/tests/.checks/ph-dungeon-music-rendered-fallback-d9525a5c6e82430298d79198c3ed8d8c/fallback-result.json) |
| Headless invalid contribution | 3 assertions. A malformed WAV selected for the classic song blocked DATA confirmation and could not resolve to the earlier stock asset. [Report](../../../main_project/tests/.checks/ph-dungeon-music-headless-invalid-524f00d2892d43d9968bdeac6f7ca377/invalid-result.json) |
| Headless full stock DATA inventory | 10 launch-route assertions. Initial comparison isolated exactly one new domain, resource and record, `av.dungeon-music:playlists#dungeon`. After reconciliation the observed and reviewed counts both read 70 domains, 87 resources and 39,641 records. [Initial comparison](../../../main_project/tests/.runs/launch-audit-headless-6403d9d76e8f40a88569b877b7fce67c/stock-result.json), [final report](../../../main_project/tests/.runs/launch-audit-headless-52d3a898fcb248b988d1bba15b75e8f2/stock-result.json) |

The rendered stock mixer result predates authored boundary switching. That
result covers the same MIDI admission, synth, mix and stock pause path. The
later rendered mod run covers the new switching rule, and the later native
writer and reader use the stock prompt rule in the final schema. Test-only
additions for later mod and recovery stages leave the writer/reader course
unchanged.

The initial phase caught a numeric fixture mismatch in the region projection,
a music pause that outlived cancelled return, and a test that used the wrong
Settings exit label. Subsequent targeted courses passed with those fixes.
Godot's Windows root certificate-store message appeared in the runner logs.
The focused local playback and SAVE checks reached successful process exit.

## Cost and release

The title has zero active voices and no playback process work once retirement
settles. The production requester reads WORLD on commitment and reads one
relevant MAPDITEM record on a stock selection boundary when the site seed is
uncached. Selection cost follows the active playlist length. Content
validation visits the declared playlist and site references and projects
only the named geography and media values.

The first headless prototype spent 617 ms in synchronous MIDI preparation at
the same PH entry. The later cancellation assertion in that run exposed a
separate pause-gate defect. Its earlier prepare observation remains useful.
The bounded worker trades time to the first audible note for an input-ready
entry and preserves the old mix while a transition prepares. The later
headless worker sample took about 903 ms, with 0.21 ms to request and 2.76 ms to
admit on the main thread. The rendered stock worker sample took about 1.06 s,
with 0.34 ms to request and 2.74 ms to admit. The stock rendered and headless
checks reported zero generator underruns. The rendered replacement course
overlapped two voices, discarded one pending preparation and reported zero
underruns. These individual course observations describe first use on this
machine.

The exact owned verifications were compacted after the engine processes
exited. Cleanup removed 151 runtime files totaling 6,621,347 logical bytes,
verified 97 archived settings, save, mod and log inputs, and preserved
116 hashed top-level evidence files. The launch script separately compacted
its final direct review storage. [Retention plan and results](../../../main_project/tests/.checks/ph-dungeon-music-retention/results.json)

## Remaining review

Real cross-setting travel requires another playable setting. The fade tests
drive controlled context inputs through the production music requester. Physical
listening and final mix judgment are open. Other PH-19 soundscape portions,
exterior and settlement music, weather playlists, combat music, cinematics,
IMP-035 combined qualification and Windows exports retain their existing gates.
No comprehensive checkpoint was authorized or run.
