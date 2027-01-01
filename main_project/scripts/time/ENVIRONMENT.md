# Weather, daylight and local presentation

[Seasonal ground, scenery and models](../av/WORLD_PRESENTATION.md#seasonal-exterior-art)
use the same resolved TIME calendar independently. For instance, a winter
Desert row with only `"Snow":1` selects flakes while the stock Desert
ground remains dry. A visual override never expires a retained outcome.

Applies to [IMP-035](../../../design_docs/development/tasks/IMP-035.md).
The [installed fixture](../../tests/climate_course.gd) demonstrates a folder,
dependent ZIP and loose override. Use capability `data.dungeon-crossing-v1`
and list the contribution in the package manifest. The host owns the
settings across doors. Patch the entrance's travel field using this envelope.

```json
{
  "domain": "world.arrivals",
  "path": "packs/ph",
  "operation": "patch",
  "entries": [{
    "id": "entrance",
    "value": {
      "travel": {
        "groups": {"Woodlands": "Coast"},
        "profiles": {"Squall": "Thunder"},
        "weather": {
          "Coast": {
            "winter": {"Squall": 3, "Rain": 1},
            "spring": {"Squall": 1, "Rain": 3},
            "summer": {"Rain": 1},
            "fall": {"Squall": 1}
          }
        },
        "intervals": {"Coast": {"Squall": [0.5, 2], "Rain": [3, 3]}},
        "schedules": {"default": [6, 18, 17, 8], "packs/classic#region-17@winter": [7, 17, 16, 8]},
        "atmosphere": {"Squall": {"archive": 20, "curve": 2, "blend": 0.4, "fog": 0.014, "fog_color": [0.22,0.26,0.32], "sun_scale": 0.75, "ambient_scale": 0.9, "stars": false}},
        "layers": {
          "roof": {"area": "building", "weather": "Squall", "loop": true, "sounds": [389], "gain": 0.18},
          "far": {"area": "building", "condition": "storm", "sounds": [350], "flash": true, "delay": 1.7}
        },
        "water": {"color": [0.055, 0.098, 0.082], "fog": 0.21, "attenuation": 0.46, "blend": 0.2}
      }
    }
  }]
}
```

## Selection and continuation

The [policy](../data/travel_policy.gd) supplies six groups, geography
defaults and stock profiles. Groups and IDs are stable ASCII identifiers
with optional hyphens. A profile maps the logical ID to Sunny, Cloudy,
Overcast, Fog, Rain, Snow or Thunder. The logical ID is what an outdoor
quest observes. Presentation carries no additional damage or hearing rule.
Patch weights by **season**. Each supplied row replaces the complete row.
Use nonnegative integer weights up to 1,000,000 with positive sum at most
4,294,967,295. Omitted weights are zero. The seven stock IDs retain their
order. Additional IDs follow in sorted order. The draw lies in [0, total).

Omit intervals for stock midnight expiry. A variable group needs a duration
for each positive outcome. Use two ordered positive game-hour endpoints
that convert to whole milliseconds. The inclusive width must fit the
weather source's bounded draw. Fixed lengths use no duration draw. The
first span starts at character creation, each next span at the last exclusive
end. The incoming season controls the new selection. The supplied profile,
active group and span must remain available on load even with future odds
or lengths changed. Removing an active group or changing its timing mode
requires explicit incompatibility handling. This includes changing a retained
daily ID's binding. A daily ID with a different profile carries that binding
until midnight. A dungeon with a weather-sensitive layer or precipitation
opening resolves its group even on first entry. A stock dungeon stays lazy.
No frame, quote or load draws.

Hours are local whole hours [dawn, dusk, lights on, lights off]. A schedule
belongs to a region and season, region, default and season, or default, in
that order. Dawn precedes dusk. A lamp interval may wrap past midnight.
A zone list under `zones` uses layout IDs. Each entry has `min`, `max`
in local metres and an explicit boolean `exposed`. The first containing box
wins. Each upper face is exclusive. WORLD applies it to a committed actor
pose. Sight of the sky, room art, illumination and sound make no change
to the authored shelter. To put a rain or snow column in an indoor opening,
add `"precipitation":true` to an exposed box. Each side must be at least
0.5 m, at most 18 m horizontally and 10 m vertically. Use up to eight
openings per layout. Position the box above the floor or water surface.
Only that column receives the effect. Keep the box clear of sheltered
overlaps. Exposure alone never creates particles.

## Art and local sound

An atmosphere uses an optional SKY archive number 0–31 and positive curve.
Optional `frames` remaps the 64 curved daylight slots. Supply 64 integers
in 0–63. Slots 0–31 select the rising half and 32–63 mirror the setting
half. An explicit `night_image` wins at night even during a storm. Otherwise
`clear_night` selects the classic night path and `stars` controls its stars.
Inclement nights default to the selected image or archive frame zero.

Use `fog_color` for an RGB override in 0–1 and `fog` for density in 0–1.
With a `fog_range` such as `[5,80]`, use depth fog between the two ordered
distances in metres. The default depth fog amount is 1. Switching modes
fades out the old density and then fades in the new one. `ambient_scale`
and `sun_scale` multiply the current daylight and weather energy, default
1 and supported from 0 to 16.

Outdoor exponential densities are in inverse metres. The shipped
`exterior-daylight.mist` input of 0.006 selects DFU 1.1.1 calibration
only while that field still comes from the original shipped definition.
Sunny and Cloudy use 0.0005, Overcast 0.0008, Rain, Thunder and Snow 0.003,
and Fog 0.05. An authored daylight `mist` (even 0.006) retains the v1
multipliers of 1, 1.15, 1.5, 1.9, 2.2, 2.1 and 3.6 respectively.
An atmosphere's `fog` wins over either default. A custom weather ID uses
its mapped profile for defaults and its own ID for atmosphere overrides.
Patching a weather key replaces that key's whole atmosphere. Other keys survive.

Ordinary haze uses the resolved panorama's lower west sample, or the
procedural horizon on fallback. Positive exponential Fog uses neutral
gray and includes the sky. Other profiles and depth ranges exclude it.
Explicit `fog_color` wins in either case. No second sun scattering or
aerial perspective tint is added. Underwater composition remains local
to the camera and blends back to current weather.

Blend times use presentation seconds, including zero. A compatible `image`
or `night_image` names an exact media export, for example
`{"provider":"coast","key":"panorama"}`. Use a 1024 × 220 full panorama
with the horizon on the last row. A required missing or mismatched export
rejects the candidate. For a cosmetic window, add a `windows` entry keyed
by the entrance ID, for example
`"rmb-00000-0010-record-00498-16":{"offset":[0,0.66,0.035],"size":[0.5,0.28],"framed":true}`.
Offset is right, up and into the room from the exit center, in metres.
Set `framed` to true for the four-pane surround. Its default is false.
Without an override the window uses the current classic view.
An unavailable `optional_image` hides just the window and records a
diagnostic. The window has no collision or gameplay portal.

Use [layer definitions](../data/environment_layers.gd) for the exact stock
names and defaults. A named definition overrides that layer as a unit.
Use `area` exterior, building, dungeon or any. Optional layout, building
type and weather filters narrow eligibility. Conditions are always, day,
night, rain, storm, water, immersed or graveyard. Lists of classic sound
ordinals are sampled uniformly. Repeat entries for integer weighting.
A loop uses one sound. Set `exclusive` to a shared name to pick a single
winner by highest priority then sorted ID. Use priority 0–8 and gain
0–2. Optional `anchor` coordinates select spatial audio and the existing
world impact attenuation and obstruction policy. Otherwise the environment
profile routes to the listener. `wait` is a pair of positive presentation
seconds. `flash_delay` and `delay` are independent offsets from the same
spot. Flashing Effects applies to every lightning occurrence. All loops
use the live effects mix and scoped minimum cinematic gain.

## Music and movies

Patch `av.dungeon-music`, path `settings` for new pools or `playlists`
for [existing dungeon themes](../../content/av/dungeon_music.json),
capability `data.dungeon-music-v1`. See the [shipped settings](../../content/av/setting_music.json)
and [playback and bank rules](../av/DUNGEON_MUSIC.md). A patch to
`rain` can supply `{"tracks":["song.raining"],"selection":"fixed"}`.
Keep the required entries of the replaced resource. Distinct
settings can switch promptly or at a boundary. A deferred outdoor change
uses the latest setting. Daily selection uses the first classic-compatible
draw for the day. Rotation uses the day modulo the size. Shuffle, fixed,
random and classic-dungeon are separate policies. A `sites` entry can
include a `setting` such as `rain` or `tavern` to override that precise
location and setting. Omission retains the dungeon mapping. A location
and setting pair has one binding. Court has precedence. A non-dungeon
site using classic dungeon selection needs an explicit seed. A playlist's
`switch_at` controls setting changes. Its optional `weather_switch`
controls weather and daylight changes within an outdoor setting. Use
`boundary` (default) or `prompt` for the latter.

The application preference `media/startup_video` controls the next first
title entry independently of `media/creation_videos`. Text collection
`settings` accepts `video.startup`, `video.saved`, `video.unsaved`
and `video.rejected`. Existing creation targets and the validated media
export contract remain in effect. AV accepts ambience gain from 0 through
1. The lowest active request applies until its owning attempt finishes.
See [video target fields](../av/NATIVE_PLAYBACK.md) for authored `skip`
and `ambience_gain` settings and the limits on intro replacements.
