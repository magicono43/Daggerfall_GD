# Dungeon ambience

[Environmental layers](../time/ENVIRONMENT.md) share the local mixer.
The dungeon program still owns its spots. Scenery and environmental
loops follow the effective cinematic gain. Lighting flashes use the live
Flashing Effects preference independently of thunder. Weather programs
default to outdoors. An authored layer must opt into other areas.

Privateer's Hold uses the [dungeon program](../../content/av/dungeon_ambience.json)
with the [local mixer profiles](../../content/av/local_audio.json). Examples
include dripping water, a distant door, wind, coins and a roar. These sounds
have no effect on doors, enemies, hearing, loot, alerts or resting.

## A loose override

Save this object as `Overrides/dungeon-spots.json` in your mod storage root.
Restart the game after editing loose files. Package rescan retains the loose
files read at startup. This override selects three sounds, doubles the relative
weight of the shorter drip and places sounds at ear height 8–12 metres away.

```json
{
  "domain": "av.local-audio",
  "path": "dungeon-ambience",
  "operation": "patch",
  "entries": [
    {
      "id": "dungeon",
      "value": {
        "interval_seconds": [8, 16],
        "distance_metres": [8, 12],
        "placement": "horizontal",
        "cues": ["drip-short", "drip-long", "door-close"]
      }
    },
    {"id": "drip-short", "value": {"weight": 2}}
  ]
}
```

For silence, patch the `dungeon` entry with `{"enabled":false}`. Fire loops,
music, enemy calls and door interactions have separate owners. To reduce
only the volume of these intermittent sounds, patch `dungeon-ambience` in
the `profiles` path with `{"gain":0.5}` in a separate file.

## Packages and media

Declare `data.local-audio-v1` and list the contribution files in the package's
`content`. The same envelope supports `add`, `patch` and `replace`. A patch
changes top-level fields, so the complete new `cues` list replaces the old list.
Normal package order and final loose overrides apply. Content remains locked
during play.

- The required `dungeon` record uses `dungeon-ambience-v1`. Its switch is
  boolean. The interval is an ordered pair of whole seconds, inclusive from
  1 to 3600. The distance pair allows finite metres from 0 to 500, in order.
  Equal endpoints fix the value. Placement is `sphere` or `horizontal`.
  The `profile` must resolve to a world profile.
- The program lists up to 64 distinct cue IDs in draw order. Each referenced
  cue uses `dungeon-spot-v1`, a `sound` and an integer `weight` from 0 to 10000.
  Zero excludes a cue. An empty or all-zero list leaves the scheduler idle.
  Complete definitions require nonempty `provenance`.
- Use a classic DAGGER.SND ordinal, an object such as `{"classic_id":242}`
  for a numeric resource ID, or an exact exported audio key. For example,
  a package that declares `data.media-v1` and exports the audio key `chime`
  can add this record to the same path using a separate `add` contribution,
  then list `custom` in the program.

```json
{
  "domain": "av.local-audio",
  "path": "dungeon-ambience",
  "operation": "add",
  "entries": [
    {
      "id": "custom",
      "value": {
        "schema": "dungeon-spot-v1",
        "sound": {"provider": "test.dungeon-ambience", "key": "chime"},
        "weight": 3,
        "provenance": {"source": "controlled package"}
      }
    }
  ]
}
```

DATA validates referenced cues, world routing and exact media exports before
publication, including suppressed definitions. Missing or incompatible exports
report the responsible field and package. An unavailable optional classic clip
instead skips playback and records one failure for that cue until retirement.
Other cues keep their weights.

## Playback and lifetime

AV compiles the weighted list once for a committed dungeon activation. Each
opportunity follows a new wait, 5–27 seconds by default. One cosmetic random
stream draws a cue and a direction with a uniform squared radius. The point
stays fixed as the listener moves. Stock distance is 10–20 metres. The profile
uses inverse gain with full volume through 13 metres, clamped at 104 metres.
The existing `power` rolloff is available too. Effects volume, mute, optional
muffling, profile gain, priority and maximum duration use the
[local mixer contract](../../../design_docs/development/M2_LOCAL_PRESENTATION_CONTRACT.md#intermittent-dungeon-sounds).

Only one spot can play at once. A busy channel, full mixer, mute or hitch
produces no backlog. Ordinary menu pause freezes the wait and lets the current
sound finish. Technical holds suspend playback. The lowest applicable AV
attenuation request controls the active sound and zero holds the scheduler.
Releasing a request preserves the current cursor. A replaced activation or
retired session releases the voice, wait, pool and failures. SAVE stores no
spot cursor, timer, cue history or random state. Loading builds a new schedule.

See the [DFU source trace, verification and mod review](../../../design_docs/development/evidence/PH-DUNGEON-AMBIENCE-2026-12-15.md)
for implemented scope and remaining contexts.
