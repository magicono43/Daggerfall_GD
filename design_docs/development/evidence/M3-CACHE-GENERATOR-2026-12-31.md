# M3 launch cache generator repair · 2026-12-31

## Cause and boundary

Reproduced the [Assignment S finding](M3-PLAYTEST-02-S-2026-12-31.md) at
`0703bbf0`. Stock composition agreed at 75 domains, 98 resources and 41,250
records. The generator mismatch disabled both reads and writes before any
packet lookup. Fresh DATA preparation succeeded with no cache observations.

Independently hashed the ten [generator files](../../../main_project/scripts/data/shipped_cache.gd)
in declared order, normalizing CRLF to LF and hashing the concatenated lowercase
UTF-8 SHA-256 hex digests. Git blobs at `6d258a69` reproduced the old pin
`06bfdc844cc06c3d631548b0c3d234cf8683c51155b0406eba4f0b375792214f`.
The first divergence was `2c4bebc4` (`65456dfb…`). Through `fd649b1e`,
`bsa_reader` and `classic_access` changed archive and image reads,
`layout_formats` changed RMB decoding, and `layout_inputs` and
`m2_layout_inputs` changed street and marker reads. HEAD, the working files
and Godot all measured `e15cd8ddefe3017b0014b3f34e0f17e5e774aafcbc07861779eaa3ecb8833927`.

## Checks before updating the project pin

Used [profile_launch.ps1](../../../main_project/tools/profile_launch.ps1) on
Windows with Godot 4.7.2 `ed1daf0bf`, a verified read-only classic installation,
isolated storage and the launcher's fixed seed and DATA clock. Paths below
are relative to `main_project/tests/.runs/`. See each source identity, fixture,
result, wall report and engine log. Headless logs include the known Windows
certificate store diagnostic accepted by the launcher.

1. `-Mode headless -Stage baselines` passed 40 checks in
   `launch-audit-headless-24e148a5ac084cb6ab8fff45e1d9a066`. Fresh typed and
   canonical byte-only candidates agreed on ordered publication, attachments,
   values, types, provenance, indexes and SAVE projections. Verified original
   encoder digests, round trips, sizes and hashes before later shipped patches.
2. `-Mode headless -Stage stock` failed the generator and missing observations
   as expected in `launch-audit-headless-ca733ae863f44c82a58d37e77dd78d4e`.
3. Extended [cache coverage](../../../main_project/tests/launch_cache_cases.gd)
   to check the measured generator, layout writes, independent truncation and
   reopening after both repairs. Copied the runtime, imports, native libraries,
   test inputs and launcher into `pin-2035/project/`. Substituted the candidate
   digest only in that copy. Ran its launcher with `-Mode headless -Stage cache`
   in `pin-2035/project/tests/.runs/launch-audit-headless-7fac4eac58cf43aebedaf2ef5cf4c3db`.
   Each row below used a separate Godot process on the same disposable installation.

| Packet | Rows | Bytes | Original contribution digest | SHA-256 of packet |
| --- | ---: | ---: | --- | --- |
| Geography | 15,325 | 23,931,464 | `479d24d8f75778bfe2f4d75bda30556b22f3bdb1e4758d8efad3c3c3537b553f` | `d22a2a49a18482fa45164e075c3534bc392d70251343af1b6ed42102a906f16a` |
| Layout with profile | 16,546 | 39,703,376 | `5c91b79e56a64cb298005fc4022803462de5aa7c28e32d584e0833a87cc2e912` | `0d2d1193886d5c209bd2e9a884f9132ad75044224a5264c74480c3111d801623` |

| Process | Geography | Layout | Checks | Headless DATA preparation (ms) |
| --- | --- | --- | ---: | ---: |
| Seed | generated and stored | generated and stored | 17 | 10585 |
| Hit | hit | hit | 15 | 8797 |
| Fault | changed byte, fresh fallback, forced write failure | hit | 15 | 11082 |
| Recover | fresh fallback, repaired | hit | 15 | 10879 |
| Layout fault | hit | truncated to 9 bytes, fresh fallback, repaired | 15 | 10253 |
| Reopen | hit | hit | 14 | 8738 |

Independently measured both files after seed and again after recovery.
Both matched fresh output byte lengths and digests. No staged file remained.
The changed MAPS.BSA fixture rejected the geography source before cache use.
Only then updated the project's generator constant. All 1,279 launcher-tracked
inputs matched the tested copy after the edit. Packet pins, version, generator
list, source checks, decoding, storage lifetime and SAVE behavior are unchanged.

## Project checks and cost

`-Mode headless -Stage stock` passed 11 checks in
`launch-audit-headless-9ef325e304d549d8a2c6ca7ec078b2d2`. Inventory stayed identical.
With empty storage, DATA preparation went from 9,833 ms with caching disabled
to 10,722 ms with both writes. Geography and layout encoding took 302 and
597 ms respectively. Background writes took 179 and 290 ms with 1.6 and
3.3 ms spent joining. Headless cache hits above took 507 and 841 ms to read
on the first reuse. These are individual samples. Stock and modified fixtures
exercise different routes. No general speedup or frame budget is inferred.

`-Mode rendered -Stage cache` passed the same six cases (91 checks) in
`launch-audit-rendered-4ea782bcdca1446185359e334bd8dddc` on Windows D3D12
Forward+ with Intel UHD 630. Engine and all recorded inputs matched the
headless candidate. DATA preparation in table order took 10,963 / 9,067 /
11,147 / 11,132 / 10,527 / 8,925 ms. Both repaired files again matched the
table and no staged file remained.

Retained compact reports, fixtures, identities and logs at the listed paths.
Removed the inactive project copy and runtime caches. The passing stock
launcher compacted its own root. No full builds retained or global storage
inventory taken. Comprehensive qualification, broad regression, performance
and platform sweeps and Windows exports remain deferred, awaiting explicit
user instruction and authorization. No milestone status changed.

## Mod support review

No gap found in the reviewed DATA publication path. On each process the fixture
changed the installed `launch.audit` patch for `climate-223` and the loose
patch for `climate-224`. The seed candidate and subsequent locked publications
contained the new values and expected winning providers, including on both
full hits and all fallback paths. The baseline comparison separately exercised
installed replacement and patch, same-ID loose precedence and rollback on
missing targets and malformed late rows. Packets contain only shipped rows
and the layout profile. No mod choice, publication ticket or saved session is
reused. This check covers registry values and provenance through startup.
It does not qualify downstream gameplay, new mod APIs or SAVE restoration.
