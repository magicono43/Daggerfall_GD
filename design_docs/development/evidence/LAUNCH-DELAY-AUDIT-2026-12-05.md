# Launch-delay examination — 2026-12-05

**Follow-up:** The user authorized recommendation1; unnecessary text-import
copies are now removed with public detachment and mod semantics preserved.
New before/after measurements found3.55s saved on direct startup and9.24s on
setup/Continue. See [implementation and targeted evidence](TEXT-INTAKE-COPY-OPTIMIZATION-2026-12-05.md).
The user also authorized recommendation2: unchanged setup candidates now avoid
repeated DATA preparation after exact freshness and owner checks. The additional
setup launch measurement improved54.91→40.77s; see [reuse evidence](SETUP-PREPARATION-REUSE-2026-12-05.md).
The user then authorized recommendation3. Compact startup metadata and narrowed
detached validator inputs measured an additional40.45→31.37s on setup launch and
31.33→26.05s on saved launch; see [catalog-copy evidence](CATALOG-PROJECTION-OPTIMIZATION-2026-12-05.md).
The original audit below remains the historical baseline; later proposals remain
unimplemented.

Requested separately after the [HUD follow-up](PH-22-H1-DFU-FOLLOWUP-2026-12-05.md).
This is measurement, source analysis and proposals. No startup optimization,
validation removal, gameplay reduction, persistent content cache or export was
implemented. Changes add opt-in diagnostic detail under `--profile-launch` and
a focused two-process reproducer. Existing timers remain available normally.

## Scope and reproducible evidence

Godot 4.7.2 `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD Graphics630, actual
current project, external `C:/Games/Daggerfall/arena2` read-only. Complete ordinary
adapter composition: **47 domains, 58 resources, 38,616 records**. No enabled
third-party mods. Disposable storage uses the standard startup and real PH
provider; stock controls trigger entry and normal retirement. The fixture's
existing generic actor-material seam is present; this opening has no opponents.
No alternate successful provider, skipped validator, OS-cache flushing, editor
import or copied/exported build. Not a cold-disk, exported-build or player-specific
mod-profile benchmark. Normal user storage is untouched.

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360'
```

Authoritative successful root:
`main_project/tests/.runs/launch-audit-rendered-fa3b542618fa469d8c5e536b4b6b004f`.
`source-identity.json` records HEAD, engine SHA256 and runtime input hashes. Each
process verifies those inputs remained unchanged. `fresh-result.json` (8 checks)
and `saved-result.json` (7 checks) pass. `*-wall.json` records process-start to
marker observation with 50ms polling resolution; engine markers follow an actual
post-draw frame. Diagnostic microseconds and rendering vary between runs; these
are samples, not a new acceptance budget. HUD's final generic-Info route filter
was subsequently corrected; it changes no measured startup algorithm or catalog
volume materially and was not included in this timing identity.

The initial root `launch-audit-rendered-e38131c22e5145f0aa10dd40fc139a01`
reached real PH readiness but exited with an active session and resource-in-use
warnings; the harness was corrected to retire through Return to Title/Discard.
Its findings were exploratory, not counted as a passing audit run. It also
confirmed default `startup/show_setup=false` auto-commits directly, so the final
fresh course explicitly controls that effective preference true to exercise
setup/Continue. It persists false for the second process's normal direct menu.
The sole stderr diagnostic in the successful runs is the existing Windows root
certificate-store message; no script or resource-in-use errors remain.

## Observed launch paths

| Milestone or interval | Explicit setup/Continue process | Saved direct-menu process |
| --- | ---: | ---: |
| Engine monotonic offset at root `_ready` | 8.66s | 8.33s |
| Initial `_ready` work through initial render | 0.19s (folder required) | 25.07s (full content/publication) |
| Folder selection through prepared setup | 25.68s | Included above |
| Continue through publication | 21.29s (second prepare) | No second preparation |
| Process start → rendered main menu | **56.37s** | **33.79s** |
| PH request → CORE ready | 2.87s | 1.39s |
| Process start → rendered PH frame | **59.87s** | **35.75s** |

Automated clicks add no human delay. Menu-to-rendered-PH elapsed time also
includes input/admission and render synchronization beyond CORE readiness.
Process teardown (~2.2–2.7s) is excluded from gameplay milestones. Filesystem,
shader and driver caches can affect repeated process measurements; the smaller
second PH time is not an optimization claim.

## Largest measured costs

Saved process `menu_preparation`:

| DATA stage | Time | Evidence / implication |
| --- | ---: | --- |
| Build/read bundled contributions | 4.34s | Classic geography/layout/faction inputs are materialized as JSON baseline envelopes. |
| Hash/decode/apply/validate contributions | 12.07s | Geography baseline 16,455,581 bytes:3.52s; layout baseline 6,988,783 bytes:1.82s. Four small text CSV applications total5.09s. |
| Detached reference-validator inputs | 4.37s | Copying exceeds actual reference validation by >3×. Already respects declared domain sets, but several sets are large. |
| Actual reference validation | 1.39s | Keep these correctness checks. |
| Other prepare/finalization work | ~0.33s | Difference from measured prepare22.51s. |
| Return detached candidate projection | 0.79s | A full-catalog projection after candidate creation. |
| Formula/view/font/preferences around DATA | ~0.007s | Not the observed bottleneck. |
| Total provider preparation | **23.31s** | Initial saved `_ready` total25.07s includes classic reader setup, commit and shell work too. |

Source traces (all project files under `main_project/scripts/`):

- `startup/startup_controller.gd`: `check_content` prepares content; with setup
  shown, `commit_content_menu` prepares again from clean defaults. Direct startup
  invokes `_commit_prepared_content` in the same stack, without a second prepare.
  `set_route` duplicates details twice, including large prepared content for setup.
- `data/definition_registry.gd`: `_prepare` gathers shipped/mod/loose inputs,
  applies records with provenance and validates references; `projection()` and
  `active()` deep-copy full catalogs. Commit already transfers private ownership;
  its public return remains detached. Do not replace this with shared mutable data.
- `data/text_catalog.gd#apply_csv`: `var working := base.duplicate(true)` copies
  **the whole catalog** per CSV. Recovery/creation/save_publication/save_slots
  are only1.2/1.9/1.8/17.1KB, yet each application takes1.25–1.29s. The timing
  includes the whole contribution; copying was not separately instrumented here,
  so exact copy-only savings remain unmeasured.
- `data/geography_inputs.gd#bundled_contributions`, `layout_inputs.gd`:
  source/profile identities are checked and baseline envelopes reconstructed;
  checked baseline bytes are already reused within a process. Each clean prepare
  still parses/applies large envelopes and reconstructs candidate indexes.
- `loc/dungeon_assembly.gd`: actual PH assembly2.66s fresh /1.18s second process,
  five block decodes,137 resource/geometry builds,99 image resources,365 instances,
  69 physics bodies,9,263 triangles. Entry is materially smaller than DATA startup.

The 8.3–8.7 seconds before root `_ready` are **not isolated further**. That span
includes engine initialization, renderer/driver setup, script/resource loading
and object construction before `_ready`. Root timing cannot assign it entirely
to D3D12, GDScript compilation or constructors. Likewise remaining classic-reader,
commit and shell overhead is not separately attributed. No CPU sampler or clean
machine/OS-cache experiment was run; do not infer a hardware defect from this.

## Recommended improvements, in order

1. **Make CSV application transactional at the touched-resource level.** Mirror
   JSON intake's shallow catalog plus deep copy of changed resources/records;
   ensure a failed row cannot mutate any input resource. Preserve provenance,
   add/replace rules and mod order. The measured5.09s per prepare is the affected
   envelope, not guaranteed recoverable time. Add rejected-late-row and detached
   input checks plus realistic full-composition before/after timing.
2. **Avoid an unchanged second full prepare on Continue.** Reuse only a current,
   validated candidate with verified package/profile/loose/source/settings input
   identity and correct reserve/commit tickets; invalidate on relevant edits or
   failures. This could remove much of the measured21.29s extra setup path, but
   must preserve current freshness guarantees. Default saved launch already avoids
   this extra prepare, so it would not solve its entire35.75s.
3. **Reduce detached cross-domain copying and oversized controller results.**
   Publish narrow validated lookup/index projections or compact readiness receipts
   instead of passing entire catalogs through setup/route/query consumers. Keep
   DATA's private ownership, atomic publication, stale-ticket rejection and
   externally detached projections. Target measured4.37s validator copying and
   .79s candidate projection; measure controller copies independently first.
4. **Cache or prebuild checked baseline representation.** Replace repeated
   classic→JSON→parse materialization with a versioned deterministic baseline or
   cache keyed by exact source/profile/adapter/schema/correction fingerprints.
   Reapply mod/loose overrides and all affected validation; missing/stale/corrupt
   caches must fail safely or rebuild. Preserve source provenance/licensing,
   known corrections and unknown-action metadata. More engineering risk than1–3.
5. **Show progress before synchronous content work and yield between safe phases.**
   Paint a loading screen before preparation, then report real stages. This
   improves responsiveness, not total work. Candidate ownership/cancellation and
   storage-thread restrictions need care; moving current mutable owners to a
   worker wholesale is not an appropriate shortcut.

After those, profile the pre-`_ready` span with engine/script-load phase markers
or a focused engine profiler, then evaluate renderer initialization versus script
construction. Do not change renderer or omit content based on this unresolved span.

## State, limits and deferred work

Opt-in diagnostics hold only the current prepare's numeric/domain/file timings;
each prepare replaces them. They have no gameplay consumers, action history or
SAVE representation and end with registry object lifetime. Audit results persist only
in isolated evidence files. No runtime behavior or accepted startup policy changed.

No broad regression/performance/platform sweep or Windows export was run.
Comprehensive checks/exports remain **deferred, awaiting explicit user instruction
and authorization**. Proposed optimizations need their own implementation,
freshness/failure coverage and targeted before/after measurement; none is claimed
implemented or qualified by this audit.

Compact cleanup/verification for both audit roots is recorded with the
[HUD follow-up](PH-22-H1-DFU-FOLLOWUP-2026-12-05.md#cleanup-and-final-inspection).
