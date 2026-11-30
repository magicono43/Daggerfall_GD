# IMP-021 — Windows debug/release export verification

The user explicitly requested Windows debug and release export verification,
received the proposed count, then authorized both execution and IMP-021-specific
wiring: “Alright, can you do that and the IMP-021-specific wiring you mentioned?”
The agreed scope is **two export builds**, each reused for **ten main courses and
two preference readers**: 20 main courses plus four fresh-process probes overall.
This authorizes this scope only, not future or unrelated verification matrices.

Started **16:14:02 EST (UTC−05:00), 2026-11-30**; estimate 25–45 minutes.
HEAD is `b1b58fd09df1380be54097e96dc0b72a2bb9d2ea`, on the user's existing branch.
The working tree already contained the preceding review and repairs; they were
preserved. No commit, push, branch/remote change, agent or chat was started.

## Export wiring

`verify_startup_export.ps1 -LootCheckpoint` adds an independent owner selection
using the existing Windows export pipeline. It performs one source-copy/import/
export per configuration, then invokes `loot_export_checkpoint.ps1` on that exact
EXE/PCK. The latter runs loot, corpse preparation and retrieval independently in
headless/rendered modes, retrieval's human-route smoke, custom mod regressions in
headless/rendered modes, and the NPC invalid-mapping regression headless.

The stock startup fixture dispatcher recognizes a fixed review selector only
inside the existing isolated fixture path. Both custom repair courses therefore
use normal packaged startup, rather than an editor-hosted script or alternate
source project. The existing corpse preference probe exposes the same settings
owner read as a static helper; exported startup calls it in a fresh OS process
after each corpse course, against that course's actual saved preference. It uses
separate startup storage and reads the original saved settings only as the probe.
Ordinary application startup and gameplay dispatch are unchanged.

The export preset explicitly includes current shipped content catalogs and the
scenario inventories. The repair scenario inventory is pinned from the preceding
passing 50/56/25-check reports. Exact expected IDs, uniqueness, expected/actual
values, engine version, display mode, exit code and script/resource/shutdown
diagnostics are checked for every main course. No count-only qualification or
fallback to source-editor results is accepted.

Each exported result supplies its actual executable path and `editor:false`.
All ten courses share recorded immutable EXE/PCK hashes. The configuration's
executable hash is checked against its installed Windows template. Independent
per-course roots prevent storage leakage. Required classic sources are held with
read-only Windows handles allowing READ sharing throughout the twelve children;
before/after source hashes are checked within that scope. This avoids repeating
expensive source hashing without allowing changes between children. External
classic/reference inputs remain read-only and are not bundled.

No dependency, native adapter, toolchain, gameplay mechanic or additional mod API
was introduced. The supported engine remains **Godot 4.7.2 stable official**.
Two source preflights preceded the builds: dependency parse, and the new normal
startup preference-reader route using a copied, previously saved disposable input.
They are source checks, not additional export builds or exported course results.

## Reproduction

```powershell
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_startup_export.ps1' -Configuration debug -LootCheckpoint -ClassicSource C:/Games/Daggerfall/arena2
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_startup_export.ps1' -Configuration release -LootCheckpoint -ClassicSource C:/Games/Daggerfall/arena2
```

Each command builds once and runs its own ten courses/two probes. It starts no
unrelated checkpoint. The existing retained non-export [repair/verification
record](IMP-021-MOD-REPAIR-VERIFICATION-2026-11-30.md) remains historical evidence
for its exact source; these export results qualify the added fixture transport
and packaged resource path. Simulated inputs/signals and rendered captures do
not establish physical mouse/controller testing or user appearance acceptance.

## Results and capture investigation

Both configurations passed **986/986 assertions** across ten independent courses
and two fresh-process preference readers each: **two builds, 20 main courses,
1,972 main assertions and four preference readers**. Debug and release executables
match their installed configuration-specific templates. The companion
[machine evidence](IMP-021-WINDOWS-EXPORT-2026-11-30.audit.json) pins executable,
PCK, fixture, source, native adapter, classic input and result hashes.

| Course | Assertions per configuration |
| --- | ---: |
| Loot headless / rendered | 90 / 101 |
| Corpse headless / rendered | 108 / 121 |
| Retrieval headless / rendered / human route | 134 / 149 / 152 |
| Mod repair headless / rendered / NPC rejection | 50 / 56 / 25 |

Visual inspection initially displayed the release repair capture as black and
the stock retrieval capture as partial. Independent Windows bitmap decoding and
SHA-256 comparisons showed both original release PNGs are byte-identical to
their complete debug counterparts. Their inventory title/frame samples contain
100 lit pixels and 17 distinct colors. This is a viewer discrepancy, not evidence
of a release rendering defect. A slower isolated replay was started for each
affected release course before that comparison resolved the hypothesis; these
are supplemental diagnostics using the existing unchanged EXE/PCK, not builds.
The original captures and results are retained without replacement.

Both supplemental release replays passed their exact maintained inventories:
56 repair and 149 retrieval assertions, **205 additional diagnostic assertions**.
They are separate from the promised 20 main courses and four preference probes.

The host harness now rejects captures missing the stock inventory title/frame
band. It accepts all four original debug/release captures and rejects a generated
black control. This checks a necessary frame condition, not every pixel or user
appearance acceptance. It is the only post-build source change: the original
executed host helper is retained as a hash-verified snapshot under the audit root, and the audit explicitly
records its changed hash. The game/PCK inputs are unchanged; the original 60 FPS
setting is retained. No additional export was needed for this host-only check.

One attempted external `--script` diagnostic did not run the requested probe in
the export and was stopped. It is an aborted diagnostic, not passing evidence.
All qualification courses and supplemental fixture replays use isolated startup
and storage. The known Windows certificate-store diagnostic is retained in logs;
script/resource/shutdown diagnostics passed the maintained filters.

## Cleanup and closeout

After all owned processes returned, both exact export roots were compacted with
absolute containment, inactivity, reparse, archive-entry/hash and authoritative
dependency checks. Only the installed-template junction itself was unlinked;
its target hashes remained unchanged. Verified source/input archives, reports,
logs, fixtures and captures remain at their recorded paths. Removed **6,379
disposable files / 1,117,758,373 logical bytes** from the two builds and **seven
files / 17,638 bytes** from the source preference preflight. **Zero full builds
remain**. These are logical payload quantities, not allocated-space claims.

The final metadata-only retention inventory measured **18,818,100,102 logical
bytes / 153,275 files** before small final audit writes. Allocated storage is
unmeasured. The eight largest older roots are identified in the companion audit
and protected outside this task's qualified ownership; no historical content
audit or unrelated deletion was performed. Exact receipts and reproducible audit
tools are under `main_project/tests/.runs/imp021-export-audit/`.

Host wiring syntax, exact source comparisons (1,234 current inputs per build,
with generated UID inputs separately identified), retained report hashes and
`git diff --check` passed. The sole post-build host capture-guard difference is
explicitly recorded above. Existing work remains uncommitted.

Completed **16:55:01 EST (UTC−05:00), 2026-11-30**; elapsed **40m 59s**.

## Remaining readiness boundaries

Export qualification does not supply real QUEST/LAW/MAGIC/ECON owners, original
or late quest intake, protected removal, recovered projectiles, unsupported
placement/streaming/rebase/population, wagon/exit/drop/dialogue/pickpocket/reset/
disposal, or IMP-023 native NPC/equipment/corpse/interaction/multi-owner restore.
Their explicit readiness and safe-save gates remain. All three increments retain
their separate acceptance; user acceptance of repairs, parent IMP-021 and M2
remains separate. Changes remain uncommitted for GitHub Desktop.
