# Catalog copy and projection optimization — 2026-12-05

User authorized the next [launch-audit](LAUNCH-DELAY-AUDIT-2026-12-05.md)
recommendation after text-copy and setup-reuse improvements: reduce unnecessary
catalog copies/oversized projections, preserve validation and mod support, and
measure additional launch benefit. Clean starting HEAD:
`ae63bdd7cd246a5134a3d732a2623dd0174889f0`. Started **15:46:08 EST**;
initial estimate 30–60 minutes. Changes are uncommitted.

## What changed

Ordinary startup previously copied complete catalogs into provider results,
controller candidates, route returns and published controller state, although
the UI consumed readiness/tickets/issues. The production path now explicitly
requests compact metadata. `prepared_content`, route details and `published`
retain plan/package/ticket/issue information without record bodies. DATA remains
the sole authoritative catalog owner.

Public DATA `prepare`, `projection`, `active` and `commit` and provider
`prepare_content` retain full detached returns by default. Their explicit compact
option omits record bodies. Staging uses current-ticket `candidate_domains` for
font/text/preference resources; stale/invalid tickets reject. Counts come from
DATA's bounded resource/count query without copying records. The benchmark's
counter consumer was updated accordingly. No hidden expensive property getter,
shared mutable DATA borrow, persistent cache or readiness shortcut was added.

Content Diagnostics still performs explicit full inspection, preserving values,
winning/contributing provenance and diagnostics. It obtains one detached catalog
and transfers that local projection into its report instead of copying it again.
Changing the report cannot change DATA. Only internal controller caches become
summaries; documented record access remains through DATA owner APIs.

Reference-validator inputs are also narrowed through an optional checked adapter
declaration, `reference_projection` within `reference_domains`:

| Mode | Supplied shape |
| --- | --- |
| `full` (default) | Existing complete detached resource and record metadata |
| `values` | Resource domain/path and record IDs with complete detached `value` |
| `kinds` | Resource domain/path and record IDs with detached `value.kind` facts |

All dictionary/array facts remain detached and mutable for the recipient;
DATA-owned records are never frozen or borrowed. Legacy adapters keep their
existing full-input contract. Unknown modes/undeclared domains reject registration.
These are trusted adapter read requirements, not extra authored-mod operations.
No record, source provenance or validation rule is removed from published DATA.

Audited opt-ins:

| Adapter | Narrowed inputs / retained facts |
| --- | --- |
| Geography | Own values only; indexing consumes kind/data/mappings, not record provenance. DATA query still supplies full record identity/provenance. |
| Layout | Geography kind facts and media export values; own complete records retain identity/winner for source mappings and failures. |
| Variants | Layout values and geographic kinds; own complete variants remain in the derived index. |
| Holidays | Geographic kind facts; complete own records retain field/identity data for the holiday index. |
| NPC archetypes | Layout values and item/spell kinds; own metadata/error attribution and other dependencies remain complete. |
| M2 scenarios | Layout values; own records and all other dependencies remain complete. |

Each actual validator was checked with both its old full input and new projection,
on valid complete-composition data and deliberately missing references. Issue
counts/digests (including source/provenance) match, as do available derived indexes.
The registry's complete resource digest stays unchanged. Record schemas, add/
replace/patch semantics, source order, omissions, exact setup-reuse freshness,
reserved commitment, persistence failure handling and application locking remain.

Current state lifetimes are unchanged: DATA owns candidate/active facts; each
validator owns its detached input/derived index under begin/finish/ticket rules;
controller summaries are replaced by current state. Detached full inspection
exists only for its actual caller. No completed-action history or SAVE change.
Contracts: [publication](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md),
[startup](../../../main_project/scripts/startup/README.md).

## Additional launch measurements

Fresh baseline already includes both earlier optimizations. Same normal
`profile_launch.ps1 -Mode rendered` route, Godot 4.7.2/D3D12 Forward+/Intel UHD 630,
read-only external classic sources and disposable storage. No other verification
or import job ran during the measurements. Both versions publish **47 domains,
58 resources and 38,616 records**, use one DATA preparation through setup/Continue,
and reach real rendered Explore PH gameplay before normal retirement.

| Process-start → rendered milestone | Before | Final after | Reduction |
| --- | ---: | ---: | ---: |
| Setup/Continue main menu | 36.804s | 27.931s | 8.873s |
| Setup/Continue gameplay | **40.445s** | **31.369s** | **9.077s / 22.4%** |
| Saved direct-start main menu | 29.176s | 24.091s | 5.086s |
| Saved direct-start gameplay | **31.326s** | **26.046s** | **5.279s / 16.9%** |
| Continue call alone | 3.278s | 1.027s | 2.251s |

Saved-start DATA preparation fell 17.592→14.645s. Reported reference-input
preparation time summed across validators fell 4.344→2.023s. These timers include
input construction/release costs, not only allocation. The returned candidate
projection timer fell 897.446ms→0.019ms on the compact path; explicit full-inspection
APIs still perform their requested copies. Removing other startup/route/commit
catalog projections contributes to the end-to-end gain as well.

These are individual sequential before/after samples, with 50ms external marker
polling and internal microsecond timers. OS/driver/shader caches were not flushed;
timing varies and this is not a cold-cache/statistical budget or exported-build
qualification. An early after-change run also passed, measuring 31.254s setup and
26.693s saved gameplay; the final version additionally handles structured kind
facts defensively and includes the maintained projection test dispatch.

Exact roots under `main_project/tests/.runs/`:

- Before: `launch-audit-rendered-815a7e6f36f24ce892c3cec91ef54e3a`.
- Early after: `launch-audit-rendered-ec2f8996a6e34f97a21ea3ed1193305d`.
- Final after: `launch-audit-rendered-701a57e6a7fd44478d237e3cc91c5e42`.
- Comparison/source-identity differences:
  `catalog-projection-optimization-20261205/comparison.json`.

Each benchmark passed 8 fresh + 7 saved route checks with exact source identities.
Engine SHA256 and HEAD match before/after. Measured changed files are registry,
six adapter declarations, provider/controller, explicit diagnostics, test dispatch
and the count-only benchmark observer. No content or native input changed.

## Targeted verification

New `catalog_projection_cases.gd` runs through the actual complete startup
composition. It compares full/narrow validator outcomes and available derived
indexes for all six opted-in owners, using typed missing-reference probes as
negative inputs. These are reference-validator probes, not new authored content.
It also checks default/legacy full projection behavior, nested isolation,
structured kind-fact isolation, compact controller caches, staging-ticket rejection,
full on-demand diagnostics, public active detachment and normal menu publication.

| Course / exact root | Result |
| --- | --- |
| Initial projection parity; `setup-preparation-headless-f0a3a9ad0710435db6b6c24331c1ffbc` | 47 assertions pass. |
| Structured kind isolation; `setup-preparation-headless-58a7198dd33f4fc5bc4cec9067df6524` | 48 assertions pass. |
| Final staging isolation/parity; `setup-preparation-headless-a6b568dbdda241e19fb73c3e6e8fcbe3` | 49 assertions pass, including detached staging-domain results. |
| Maintained rendered publication; `setup-preparation-rendered-bae9130f63e440e2806ce02a6a975ca3` | 117 assertions pass, including actual UI omission/Continue and locking. |
| Maintained headless publication; `setup-preparation-headless-ca90b9324c93490e9d7488268b4c23d7` | 111 assertions pass, including mod order, references, omissions and persistence failures. |
| Setup/reuse regression; `setup-preparation-headless-895a0318c27d4e1087e87a651ce454ac` | 53 assertions pass with compact controller caches; byte edits, failures, reservations, source stability and locking preserved. |

Commands use the direct runner without copied projects or historical artifacts:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage projections'
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage boundaries
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage publication
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode rendered -Stage publication
```

The latter three commands run under PowerShell 7 like the first. Complete fixture
identities/inventories and runtime hashes are checked. The Windows root-certificate
store diagnostic remains unrelated. No source/classic/reference content, normal
player storage, dependency/toolchain or gameplay policy changes.

Broad project/mod/performance/platform matrices and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**. Previous
accepted features and open real-owner/joint/parent gates retain their status.
Other launch-audit proposals are not implemented by this task.

## Cleanup and completion

All owned launchers returned and ordinary engine/decoder activity inventory was
empty. Compacted 9 exact owned inactive direct-launch roots. Archived and verified
90 runtime/input entries before removing 90 isolated files / 2,635,583 logical
bytes. Reports, typed fixtures, source identities, logs, reviewed rendered capture
and compact recovery inputs remain at their paths. No copied project/export or
full build was created or retained; no global history scan or allocated-byte claim.

Independent verification checked 90 recovery entries, 102 retained evidence hashes,
873 current runtime-input hashes and all final 49/53/111/117 assertion inventories.
It also checked unchanged 58 resources /38,616 records and one DATA preparation
in both measured versions. Exact deletion plans and receipts are in
`main_project/tests/.runs/catalog-projection-optimization-20261205/`:
`cleanup.json`, `verification.json`, `comparison.json`. Absolute containment,
no-reparse, activity and recovery/evidence hash checks guarded native PowerShell
deletion. External classic/reference data and ordinary player storage were untouched.
`git diff --check` passed.

Finished **2026-12-05 16:12 EST**. Changes remain uncommitted for user review.
