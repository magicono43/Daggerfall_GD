# Text CSV intake copy optimization — 2026-12-05

User authorized the first recommendation from the
[launch audit](LAUNCH-DELAY-AUDIT-2026-12-05.md): remove unnecessary text-import
copies, preserve functionality/mod support, and measure launch improvement.
Initial working tree was clean at `8088f760b9d350c29f64e6e519a3e2375d2e91c8`.
Started **14:48:48 EST**, initial estimate20–40 minutes. Changes are uncommitted.

## Implementation and ownership

`text_catalog.gd` keeps the public three-argument `apply_csv` behavior: a successful
return is detached from every mutable input resource. Authoring/import callers
retain the same semantics. The registry's private candidate intake now calls
`_apply_owned_csv`, creating a shallow outer map and deep-copying each touched
text collection once per CSV. Untouched resources stay inside DATA ownership;
neither route exposes a mutable active/candidate projection to external callers.
Other CSV adapters without this optional private method keep their existing
public dispatch. Registry public `apply_contribution` still detaches the complete
input before using private intake.

Both entry points use one parser/validator/provenance implementation. A late
structural failure discards all writes across every touched collection; semantic
entry usability still uses the existing fallback rules. There is no change to
schema/codec versions, add/replace rules, source order, package/loose precedence,
omission, locking, locale selection, essential fallback, provenance or SAVE.
The only added processing record is the local set of collections copied during
one file; it is released when that call returns. No retained receipt/history,
persistent cache, new dependency, native change or gameplay policy was introduced.

Affected implementation: `scripts/data/text_catalog.gd` and
`scripts/data/definition_registry.gd` under `main_project/`. Maintained contracts:
[TEXT_CATALOGS.md](../../../main_project/scripts/data/TEXT_CATALOGS.md) and
[DEFINITION_PUBLICATION.md](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md).

## Before/after measurement

Both samples use the unchanged `profile_launch.ps1 -Mode rendered` course:
complete ordinary composition, real menu/Explore PH entry and normal retirement,
Godot4.7.2, D3D12 Forward+, Intel UHD630, external classic data read-only.
Fresh isolated storage is followed by a second process using its saved settings.
Explicit setup is controlled on for the first process, default direct menu for
the second. No human pause is included. One demanding process ran at a time;
no concurrent imports/tests ran during timing.

| Process-start → rendered milestone | Before | After | Reduction |
| --- | ---: | ---: | ---: |
| Setup/Continue main menu | 57.64s | 48.85s | 8.79s |
| Setup/Continue PH gameplay | **61.62s** | **52.37s** | **9.24s /15.0%** |
| Saved-startup main menu | 33.81s | 30.26s | 3.55s |
| Saved-startup PH gameplay | **35.77s** | **32.22s** | **3.55s /9.9%** |

| Four shipped CSV applications combined | Before | After |
| --- | ---: | ---: |
| Initial setup preparation | 5,096.011ms | 38.639ms |
| Continue preparation | 4,486.813ms | 28.885ms |
| Saved-startup preparation | **4,979.690ms** | **28.527ms** |

Saved-startup CSV intake time fell99.4%; total provider preparation fell22.69s
to18.61s. The end-to-end benefit is smaller because other stages vary and remain
expensive. Engine time before root `_ready`, for example, was8.97s before versus
9.43s after in the saved process. Setup performs two preparations, so its gain
is larger. No preparation/validation phase was skipped to obtain these results.

These are one sequential before/after pair per route, with50ms external marker
polling and internal microsecond timers. OS/driver/shader caches were not flushed;
this is not a cold-cache benchmark, statistical performance budget or exported
build measurement. Use the measured reduction as an observed result, not a fixed
guarantee on every machine/profile. Earlier audit samples remain historical.

Both versions published **47 domains /58 resources /38,616 records**. Independent
identity comparison confirms the only measured runtime-input differences were
the two intended `.gd` files; engine SHA256, HEAD and every other measured input
matched. Exact sources/results under `main_project/tests/.runs/`:

- Before: `launch-audit-rendered-ba81b744cd154ee6922b68d414e6b2f3`.
- After: `launch-audit-rendered-66b6f5729fd548f5a0de2269f4393b35`.
- Numeric comparison and identity check:
  `text-intake-optimization-20261205/comparison.json`.

Reproduce the launch comparison after checking current inputs:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360'
```

## Targeted verification

| Check | Outcome / evidence |
| --- | --- |
| New `text_intake_checks.gd` | 29 checks pass in `text-intake-42a0c4fe803b430aa285db515456af79/result.json`: public/private output equivalence including provenance; multi-collection/multi-locale file; success and late-failure input immutability; duplicate/missing/unsupported/classification/malformed-row failures; nested isolation of existing and untouched records within touched collections; public unrelated-resource isolation; no full copy of unrelated resources in owned path; registry public detachment; legacy three-argument CSV adapter dispatch; author-codec page controls and stable variant identities. Initial harness parse needed an explicit Dictionary annotation; corrected before passing. |
| Maintained headless `text/text-v1` | 121 checks pass; `verification-headless-c86351c6454e4f0f8438649578caf309/report.json`. Two ordered packages, normalized file order, loose override, invalid-file nonpublication, omission/rebuild, deterministic result, selected/base/source/essential fallback, token validation, identity/provenance, resource locks and detached query results. |
| Maintained rendered `text/text-v1` | 127 checks pass; `verification-rendered-640b9a300dfd4b759d26b012b0794a14/report.json`. Independent rendered run, reachable essential recovery controls and real main-menu text; `text-main-menu.png` reviewed. |
| Before and after rendered startup | Each passes8 fresh +7 saved route checks through the complete composition and actual PH readiness/retirement. Source identities verified by launcher. |

The public authoring caller (`translation_import.gd`) still uses `apply_csv`;
no authoring format or publication boundary changes. No source/reference/classic
content or normal player storage was changed. The standard root-certificate-store
diagnostic remains present; it is unrelated to this optimization.

Broader project/regression matrices, remaining audit recommendations and Windows
debug/release exports are **deferred, awaiting explicit user instruction and
authorization**. IMP-007's prior accepted increments and open real-owner/shared
integration gates keep their status; this is a bounded performance repair.

## Cleanup and final inspection

All owned launchers returned; ordinary engine/decoder activity inventory was
empty. Two exact copied verification projects and the two direct benchmark roots
were compacted under standing cleanup authorization. Removed11,334 copied/cache/
isolated-runtime files totaling808,451,796 logical bytes. No full build remains.
Reports, typed fixtures, captures and compact source/recovery archives remain at
their paths; runtime inputs are in `recovery-inputs.zip` rather than extracted.

The existing general verification runner copied `tests/.checks` into its
disposable runtime. Those copied historical entries were removed from the new
source archives only after checking identical originals by exact path/hash;
original `.checks` data was untouched. No global artifact/policy scan or runner
redesign was performed. Compact archives retain the actual course source inputs
without native/bank dependencies whose authoritative hashes matched. Archive
replacement created new archives and verified them before removing duplicates.

Independent cleanup verification checked4,464 source archive entries,66 unique
runtime recovery entries,182 retained evidence hashes and430 final measured
runtime-input hashes. The29-check fixture's final source SHA256 is recorded too.
Receipts, deletion plans and numeric comparison are in
`main_project/tests/.runs/text-intake-optimization-20261205/`:
`copied-project-cleanup.json`, `cleanup.json`, `archive-trim.json`,
`cleanup-verification.json`, `comparison.json`. Absolute containment, no-reparse
checks and recovery/evidence hash checks preceded native PowerShell deletion.
No external/classic/user-data mutation or allocated-space saving is claimed.

`git diff --check` passed. Finished **2026-12-05 15:04 EST**; changes are left
uncommitted for user review.
