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

## Automated requalification

The manual run above supplied the reference behavior. The
[automated command](../../../main_project/tools/requalify_launch_cache.ps1)
runs only on explicit invocation under the [targeted policy](../TARGETED_VERIFICATION.md#launch-cache-requalification).
These checks used the working tree at `2f910402` with the tool, launcher and
cache test edits. All roots below are under `main_project/tests/.runs/`.

- The working project matched the existing pin. The initial command took
  174 ms and a call with absent engine and classic paths took 136 ms. Neither
  created a copy, launched Godot or wrote the pin.
- `& ./main_project/tests/tools/launch_cache_cases.ps1` passed 15 checks in
  `lcq-tests-14ef05560c99491e95a98ea0a32655ed`. These include LF normalization,
  declaration-only replacement, malformed inputs and a simulated confirmation
  failure with byte-exact rollback. Simulated concurrent edits before update and
  during rollback survived. PowerShell parsing passed. Godot checked
  `res://tests/launch_cache_cases.gd` in `lcq-parse-9487f0c4a3d94db78ddb4b44fe79de83`.
- Copied the launch inputs to `lcq-7caa6595860343d99649d2f38098f681/project/`
  and appended a blank line and `# Requalification integration fixture only.`
  to its `scripts/data/bsa_reader.gd`. Ran the copy's
  `tools/requalify_launch_cache.ps1` with default arguments. The following
  qualification records are relative to **that copy's** `tests/.runs/`.
- `lcq-34edd13384684fb5b48d718b3bdbdeef/qualification.json` records the
  410-second run, engine, four child roots, outcomes and identical packets.
  The tool rejected a simultaneous invocation. Headless baselines passed 40,
  then six separate headless cache processes passed 95 including committed
  file checks after both seed and recovery. Only then did the fixture pin
  change to `6001a0434768fe6cf58b9bebbbd7c43987c623c13f78bf8cb0b53557c3574a5b`.
  Headless stock passed 11 at 75/98/41,250 and six separate rendered D3D12
  processes passed 95. Both cache runs included current installed and loose
  winners. Compared 2,661 input hashes with the original project. Only the
  intentional comment and the pin differed. Repeating the command skipped in
  82 ms. Timings are single observations on this host.
- In the same disposable fixture, changed the generated name for climate 223
  from `Ocean` to `Oceax`. The input comparison identified `geography_inputs.gd`.
  In `lcq-f4a99942ce1148d6994a6218b6b8a293/qualification.json` the tool stopped
  at baselines (`launch-audit-headless-06c6fb74aa594970ad2a290cf61bd199`).
  Both encoder identity and packet SHA-256 rejected the changed contents,
  despite matching row count, size and round trip. Verified the pin file
  remained byte-identical, the marker was released and no candidate ran.

Verified the four successful archive hashes, stage results and failure evidence
after removing both project copies. No full build retained or global inventory
taken. No player storage or real generator changed. The helper tests simulate
final failure and competing edits. A hard process kill was not exercised.
The authorization limits of the manual checks above still apply.

## Hard termination and recovery

All roots below are under `main_project/tests/.runs/`. Used the same Windows
engine and sources as above. In each disposable project appended a blank line
and `# Simulated interruption test.` to `bsa_reader.gd`, then invoked the tool
in a separate PowerShell process. Waited for the new pin and the stock draw
marker. Killed just the owned PowerShell process, leaving its Godot child
alone. See each outer root's `interrupted.json`, `child.log` and
`project/tests/.runs/` for the exact launches.

- **Before** · `lcq-5def03e228c145d0b6b35a88bd44e741`. A small reproduction
  in `small/` and the real launch both bypassed the exception rollback.
  After 40 baseline and 95 cache checks the parent exited −1. Stock continued
  afterward. The proposed pin `f200b689…` and exact backup survived, with a
  path-only marker and no qualification report. A retry after child exit
  remained blocked. No interrupted run counts as a pass.
- **Repair** · A Windows exclusive handle spans preparation, publication,
  confirmation and report closure. Redirected children inherit the lock.
  Before launch the tool atomically publishes the exact run and both source
  identities. Until the marker moves to `closed.json`, the next invocation
  checks for recovery ahead of the matching-pin shortcut. It restores only
  when reversing the single declaration reproduces the verified backup.
  An already restored original requires no write. The pending record becomes
  `interrupted.json` and cannot grant credit. The candidate copy is removed
  before the source change. Recovery never removes an abandoned run tree.
- **After** · `lcq-64cb46d1e4f54904bab597db01db438d`. Terminated the real
  parent again after publication. `early.json` records the surviving Godot
  processes and a blocked `-RecoverOnly` attempt with the file untouched.
  Once those processes exited, installed the additional recovery checks for
  inconsistent pin pairs and replayed markers in the fixture. Preserved the
  earlier helper in `interrupted-helper.txt`. The normal command restored the
  original bytes before starting a new baseline. Compared its source identity
  and both publication backups with the working project's unchanged file.
  The interrupted run is `lcq-653d5faa0a1d44cb874a4c9085563d65` under that
  fixture's `project/tests/.runs/`.
- **Fast coverage** · `& ./main_project/tests/tools/launch_cache_interruptions.ps1`
  passed 21 in `lcq-stop-a524210b69f24e41a0e3f2a80f1a9e2f`.
  Killed real PowerShell workers around the pin owner before replacement,
  during confirmation, after rollback and after closure. Exercised active
  exclusion, repeated recovery, intervening edits, malformed records, invalid
  run binding, corrupt backup and replay. The first fixtures exposed a string
  argument selecting the async overload of FileStream. Explicit FileOptions
  now selects deletion on close. A later test exposed an ambiguous declaration
  diagnostic for an edited file. Compare the complete identity first.
  The original helper tests passed 15 in `lcq-tests-4fb0806d669046f28a27af395a4995c1`.
- **Full retry** · Under the second fixture, the fresh
  `lcq-5e2931b309be46159c3b9921d9cfc15f/qualification.json` and `closed.json`
  record 40 baseline, 95 headless cache, 11 stock and 95 rendered cache
  checks. The 407-second retry repeated all four stages. It retained the same
  packet identities and stock inventory and honored updated mod and loose
  winners. The next call skipped and `-RecoverOnly` found no pending run.

Removed the inactive project copies and interrupted runtime caches. Rechecked
the four archive hashes, results and interrupted launch evidence afterward.
No full builds retained. Global storage was not measured.

This covers process death on Windows with the console launcher. It does not
simulate power loss or storage failure. Recovery happens on the next command.
Legacy path-only markers lack the source hashes needed for automatic rollback.
Preserve them for manual reconciliation. No changes to runtime code, real
generator inputs, pin, SAVE, export or milestone status. The scope limits
above remain in effect.
