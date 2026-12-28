# Dungeon music

**IMP-035.** One requester also serves exterior and indoor settings.
See [weather and local presentation](../time/ENVIRONMENT.md). WORLD
projects committed location type, building type and faction, or a checked
castle volume. Court takes priority when supplied. Real court entry
remains with LAW. During an outdoor weather change retain the playing
instance and choose from the latest context at its next boundary. On an
interrupted transition reuse any still-audible matching instance.

The checked Privateer's Hold fixture and native load select dungeon music
after CORE publishes a playable session and WORLD reports a committed dungeon
site with live LOC geometry. Other dungeon interiors can use the same requester
when their gameplay paths publish that context. AV music has no gameplay or
hearing authority.

## Source and selection

The ordered General MIDI pool comes from DFU 1.1.1
`Assets/Scripts/Game/SongManager.cs` (`_dungeonSongs`, `SelectCurrentSong`).
DFU's alternate FM pool uses a separate setting. Its dungeon choice casts
`Dungeon.RecordElement.Header.Unknown2` to 16 bits, XORs it with the region byte
shifted by 8, and takes one `DFRandom.rand()` result modulo pool length.
The selector here computes that single draw locally. DFU's reference source
is MIT-licensed. Track IDs refer to named records read from the player's
classic archive under its original license. The shipped contribution contains
IDs and policy data. It copies no score bytes or DFU audio.

`MapsFile.ReadLocationRecordElement` places the field 27 bytes into the
112-byte header following the door list. In pinned MAPS.BSA, Privateer's Hold
uses region 17, classic location ID 50049, MAPDITEM container ordinal 69 and
field byte offset 10621 within that record. Its field value 30 yields seed
4382, draw 24690 and playlist index 0, `song.dungeon` (`DUNGEON.HMI`).
Native and mod sites can declare their own compatible seed or use fixed or
shuffle selection. A site missing the required seed inputs follows optional
music recovery.

DFU updates its context during play, chooses on playlist/day/location changes,
and suppresses a restart when the selected song is already playing. Its player
stops the previous song, then checks recorded import, replacement MIDI and
packaged MIDI for playback. It can restart a stopped score, and mutes for
video. This implementation follows AV-011/012's dungeon rules. It preserves
same-playlist playback on site changes, selects at the next natural boundary,
prepares an incoming voice before blending a distinct setting, and resolves
recordings independently of sound banks. Monotonic presentation time drives
the blend. A repeat selected at a natural end is valid.

## Content

`av.dungeon-music` uses `dungeon-music-v1` and normal DATA add, replace and patch
contributions. The stock `playlists#dungeon` entry is the default for committed
dungeon interiors. A playlist has the following fields in addition to
`schema`, `kind: "playlist"` and provenance.

- `tracks` is an ordered, nonempty list of up to 64 distinct logical media target
  IDs. Targets must resolve to recorded audio or MIDI.
- `selection` supports `classic-dungeon`, `fixed` (one track), `shuffle`
  (draw without replacement until refill), `daily` (first day-seeded draw),
  `rotation` (day modulo count) and `random` (isolated presentation draw).
  Days are complete 1,440-minute periods since the classic epoch.
- `switch_at` is `prompt` (stock) or `boundary` for a distinct playlist. A
  deferred selection uses the latest context when the current score reaches
  its next usable boundary.
- Optional `weather_switch` is `boundary` (stock) or `prompt` within
  the same outdoor setting. Check the audible setting when retargeting.
  A pending admission has no authority to keep indoor music playing outdoors.
- `blend_seconds` is a finite value from 0 to 5. The default linear blend is
  0.6 seconds. An authored value of zero switches immediately.
- `fallback` is null or one distinct compatible logical track. The stock
  fallback is diagnosed silence.

Optional records under `sites` use `kind: "site"`, a published geography
`location` reference such as `packs/classic#place-04310`, a `playlist` ID, and
`seed` (null for the classic site input, or a compatible unsigned 16-bit seed).
Each mapping can specify a stock `setting`, defaulting to `dungeon`.
Allow one winning mapping per location and setting. A site mapping takes
priority over that setting's default playlist. Court is reserved. An explicit
seed is required to use classic dungeon selection at a non-dungeon binding.
Every record requires provenance.

The separate [settings](../../content/av/setting_music.json) resource
holds the additional named pools. Replacing `playlists` leaves these
settings intact. Give custom playlists distinct IDs across both resources.
DATA checks the defaults after all contributions. If a whole-resource
replacement removes it, the diagnostic identifies that replacement's file
and omission token even after unrelated additions. A later contribution
can restore the default before publication. Explicit omission rebuilds
and revalidates the remaining content.

Mods can point a stock `song.*` target at an admitted MIDI or recorded WAV/Ogg
export using `media.assets`. Added songs use the normal
`asset.<origin provider>.<local>` target IDs. Invalid selected asset or
definition contributions use DATA's explicit repair/omission flow. Missing
classic MIDI does not gate title or gameplay. The classic source commit
captures the optional MIDI.BSA directory, and each admission reads and decodes
only the selected score. SoundFont capture follows [native playback](NATIVE_PLAYBACK.md).

This loose contribution selects a fixed theme for the default dungeon
playlist. It also applies any installed media replacement for that song.

```json
{
  "domain": "av.dungeon-music",
  "path": "playlists",
  "operation": "patch",
  "entries": [{
    "id": "dungeon",
    "value": {"tracks": ["song.dungeon8"], "selection": "fixed"}
  }]
}
```

## Lifetime and recovery

The requester reacts to CORE/LOC publication, gates and real audio boundaries.
It makes no per-frame context query. It keeps the current site and playlist, a
shuffle bag when applicable, and up to three mixer instances through an
interrupted blend. Returning to an audible song retargets immediately from
current gains, even with all three in use. Only a new admission waits for a
slot or an obsolete worker. Keep one selected track without another draw
until dispatch, supersession or retirement.
Fixed and stock-selected MIDI use the existing whole-score loop and its
selection boundary. Recordings and shuffled MIDI use natural endings.
One worker prepares an isolated MIDI candidate. The current selection takes it
after join, and shutdown joins outstanding work.
The site mappings apply to the dungeon interior pool only. Court and castle
settings have independent priority. Title and session
retirement stop the outgoing scope immediately.

Pause, focus loss, cinematic windows and covered CORE operations suspend
playback and fades. Ground and attack-recovery simulation holds let music
continue. Settings persist application music volume (default 70%) and an
independent mute. Mute and volume apply to the mix without seeking. Accepted
live changes apply even if persistence fails. The Settings Retry Save action
can persist them without restarting playback.

On failure, AV can keep an audible eligible instance and restore its full
gain, start the declared fallback, or diagnose silence. The same failing
selection does not retry each frame or each fallback boundary. Terminals from
retired scopes cannot mutate the current request. The latest issue and any
transient recovery work are released with the context. SAVE captures no music
records. A successful load constructs fresh playback from the restored
WORLD site and effective application preferences. Positions, buffers, shuffle
order and fades are transient.

## Focused checks

Use [the music launcher](../../tools/verify_ph_dungeon_music.ps1) with
`-Mode headless -Stage references` for omission and empty-capture checks
or `-Stage buffer` for native sample parity. Rendered `rapid` drives the
three-voice limit. Rendered `entry` measures first and repeat Explore,
`voices` controls the active count in one room and `replacement` measures
a large MIDI override. The ordinary stock fixture separately converts all
15 tracks. See the [measured results](../../../design_docs/development/evidence/PH-19-DUNGEON-MUSIC-WORKFLOW-FOLLOWUP-2026-12-13.md).
