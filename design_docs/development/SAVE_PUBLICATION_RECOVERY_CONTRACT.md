# SAVE publication and recovery v1

**2026-12-01 presentation repair/qualification:** The [repair ledger](evidence/IMP-022-MOD-SUPPORT-REPAIR-2026-12-01.md)
records catalog-resolved details/outcomes and specifically authorized debug/release
IMP-022 export qualification. Publication keeps its existing `save-publication`
action/phase labels and shares metadata/outcome presentation with `save-slots`;
raw owner diagnostics remain available in tooltips. Durable protocol functions,
native adapter and owner schemas remain unchanged. Historical export deferrals
below retain their original scope; no native reconstruction or milestone gate is
closed by these exported consumer checks.

**Increment-3 extension:** The [slot/workflow contract](SAVE_SLOT_WORKFLOW_CONTRACT.md)
adds readable v1 / writable v2 catalog allocation, v2 catalog-only witnesses,
recognized unavailable payloads, stable management, quicksave policy and the native
selection consumer. Its rules supersede the Increment-2-only statements below
that every payload must be available before browsing, or that allocation/picker
consumers remain unimplemented. Authority/witness corruption still blocks; bundle
integrity and real preflight are not waived. The original protocol/evidence below
remain the historical accepted Increment-2 baseline with component freshness limits.

IMP-022 Increment 2 implements GAD-01/02/03/04/11 and SAVE-006's coherent
publication boundary. Capture and payload encoding remain governed by
[the capture/format contract](SAVE_CAPTURE_FORMAT_CONTRACT.md). This boundary
does not restore a room, enumerate a finished picker, allocate quicksave policy
numbers, or accept IMP-022/M2. See the [execution ledger](evidence/IMP-022-INCREMENT-2-2026-11-30.md).

## Composition and public requests

`StartupStorageOwner.publication` owns `publication_catalog.gd` beneath the
leased root's `saves/`. Storage resolves recovery before returning usable startup
context; a damaged/unsupported/unreadable authority routes to storage recovery.
An absent catalog and absent intent mean a first, empty collection. An intent
beside a missing catalog never means empty. No ZIP scan establishes saves.

`core.saves.reserve(identity, expected_revision, expected_generation, label)`
checks the current character projection from CHAR's entry provider and SAVE's
current slot/revision. It returns the existing five-field capture target. The
slot label is nonblank and at most 256 characters and never names a file. Identities and
revisions retain canonical decimal uint64 domains; zero denotes absent previous
generation/revision. The new generation must differ from current generations.
Reservation is optimistic: another completed mutation invalidates it rather
than retargeting it. Increment 3 supplies ordinary slot/number allocation policy.

`await core.saves.publish(request, checked_quick_fields = {})` consumes exactly
the existing four-field `{session, operation, mode, target}` request. It detaches
the request and quick fields before any callback or asynchronous work. Both
manual and quick publication call `core.saves.capture`; stock missing owners and
all existing ITEM/TIME unsupported-state gates remain effective. Only this
operation can capture while publication is pending. The legacy entry-target
projection remains usable for candidate-only capture; publishing substitutes
SAVE's validated target authority and revalidates before commitment.

`checked_quick_fields` is empty, or exactly `{expected: {slot, number}, slot,
number}` for this character. `expected` must equal the current quick record
(default `{slot:"0", number:"0"}`), slot must equal the publication target, and
number is unchanged or its exact decimal successor. Manual publication rejects
these fields. This is a checked atomic storage seam, not an implemented default/
append policy, shortcut, designation UI, or independent numbering allocator.

`publication_state()` exposes detached operation/session/phase and recovery
status. `progress` is scoped and reports phases, never guessed percentages or
committed success. `terminal` emits one detached outcome for an admitted live
operation only after its authority is known. Admission rejection starts no work.
An uncertain return has `pending:true` and **no committed claim**; it emits no
terminal outcome. `retry_recovery()` is admitted only for that uncertain operation,
after the worker has joined. Repeated/reentrant work cannot resolve an active
worker early or publish a second terminal outcome. No cross-launch CORE outcome
ledger or replay is introduced.

Coordinator progress/terminal notification and catalog transition guards reject
reentrant resolution, commitment, recovery and cleanup. Catalog preparation,
replacement, recovery and settlement serialize their filesystem callbacks as
well as ordinary SAVE requests. Internal settlement keeps cleanup inside that
guard; public cleanup retry cannot delete a candidate being written.
Successful retry clears the owner's pending warning and emits root-scoped
`cleanup_changed` housekeeping feedback, never a second save terminal outcome.
Retry holds the original storage lease and suppresses reentrant admission through
the mutation/notification. The shell refreshes its feedback from that owner result.

## Isolation and lifetime

Owner validation, CORE/CHAR/DATA checks, scene/render work, and catalog policy
stay on the main thread. Capture validates and deeply detaches before releasing
its simulation/input token. Independent holds survive. Gameplay may advance
while the generation encodes and stages.

Owners validate both the original payload and the bounded JSON reader's shared
canonical numeric projection before handoff. An owner that accepts an integral
float but rejects its normalized integer representation fails capture; publication
must not create a required record that its own reader rejects. Normalization uses
a detached copy, never changes source numeric types, and does not invent a schema
migration. Encoding/parsing remain isolated work rather than repeated JSON work
inside the capture hold.

`publication_job.gd` receives only detached snapshot values, bytes, an owned path
and a controlled fault string. Its encoder checks canonical encoded payloads
against the exact already owner-validated detached payloads. It never receives
CORE, live owner validator Callables, a leased adapter, a scene, or a renderer.
The existing public bundle encoder still performs owner validation when used
directly. The worker writes/closes the candidate, reopens with the archive bound,
compares exact bytes and checks archive integrity. A joined worker is the only
source of a completion; there is no external completion/retarget API.

**R2, 2026-12-31.** For each present captured record the worker retains
an independent copy of its first canonical encoding for that job alone.
Decode the assembled ZIP through the full reader and re-encode each
decoded payload for exact comparison with that copy. Release these bytes
with the local validators when encoding returns. No reuse across jobs,
no trust in a digest alone and no change to staged or committed readback.

CORE rejects lifecycle changes while SAVE publication is pending without adding
a simulation/input hold. Required-service/readiness loss, provider/character,
session, DATA ticket or root change rejects precommit work. Shutdown waits for
publication and offers Retry Save Recovery if commitment is uncertain.
`StartupStorageAdapter.begin_save_work/end_save_work` prevents ordinary lease
release until known settlement. Failure retains the current in-memory session
and selected root. An uncertain commitment retains both exclusion and lease.
CORE's disposal path first asks SAVE to dispose; pending work refuses disposal.
Known settlement permits disconnecting owned subscriptions, preventing service/UI
reference cycles without abandoning a worker or unresolved catalog.

## Durable schemas and bounds

The sole authority is `catalog.json`, a `save-catalog-v1` document with exactly
`schema`, decimal `revision`, `slots`, and `quick`. `slots` is keyed by
`character/slot`; each value has exactly:

- `identity`: character, slot, generation decimal strings;
- `file`: `gen-` plus 61 lowercase hexadecimal nonce characters plus `.zip`;
- `bytes`: positive bounded decimal byte length;
- `sha256`: the generation's required whole-file SHA-256;
- `metadata`: this generation's captured display metadata and TIME projection.

`quick` maps character to `{slot, number}` decimal strings. Nonzero designations
must reference a slot in that character. Changes to slot, metadata, designation
and sequence occur in one next revision. Identical display labels are harmless.

`intent.json` is `save-publication-intent-v1`, exactly `{schema, old, next,
candidate, retire}`. `old` and `next` are complete bounded catalogs, next revision
is old's exact successor, candidate is its matching new slot reference, and
retire is an array of owned generation references. It is a recovery witness and
cleanup ledger, **never an alternate committed catalog**. The last witness is
retained after cleanup; it contains metadata/ownership, not recovery payload
generations. Successfully removed retirement entries are pruned from the next
witness. Outstanding cleanup is carried forward, bounded, and cannot be dropped
to admit more work.

Catalog and intent inputs/outputs are each limited to 2 MiB, bounded JSON grammar
and 100,000 values, at most 4,096 slots/quick records/retirement references, and
the existing 64 MiB generation archive bound. Both count and byte/value limits
apply; 4,096 is not a promise that every maximum-sized record fits. Numeric
identities never round through JSON doubles. No migration/default substitution
for required owner/mod data is introduced. Bundle optional display recovery and
preview policies are unchanged. The catalog's own authority schema must remain
valid; a corrupt catalog is not silently reconstructed from bundle metadata.

Catalog state and recovery records are owner-private. Diagnostic getters and
the explicit full projection detach values; projection rejects pending recovery/
publication. Target lookup uses owner-maintained generation/slot indexes rather
than copying the catalog or rebuilding an owner graph. Full copies belong to
atomic next-revision construction and explicit full projections, not point queries.

## Filesystem protocol and commit point

All filenames are confined to the original canonical leased save directory.
Native `inspect` rejects reparse/multiply-linked authority and cleanup paths.
There is no arbitrary path extraction or recursive cleanup.

1. Capture and encode isolated data. Before any candidate file exists, choose an
   unoccupied cryptographic nonce filename. No display label becomes a path.
2. For the first write, stage/read back/replace an explicit empty revision-zero
   catalog. Verify it by reopening. This is initialization, not a committed slot.
3. Stage/read back the bounded intent and replace `intent.json`. Reopen and
   require exact intended ownership before writing candidate bytes. If uncertain,
   retain the operation/lease and require recovery.
4. Worker-write `candidate.zip.staged`, close and validate its exact bytes.
5. Main-thread native replacement flushes that file and renames it to its unique
   final generation filename. Reopen/hash-check final bytes. Catalog still selects
   the old revision. A failed first save has no slot.
6. Revalidate original scope/root and expected catalog. Stage/read back the entire
   next catalog. **Replacing `catalog.json` is the only save commitment.**
7. Regardless of replacement return code, reopen catalog. Exact witnessed old
   means no commit; exact witnessed next means committed. Neither/unreadable means
   uncertain: preserve evidence, block conflicts and lease release, and retry
   recovery. Never infer authority from newest filename, staged content or an
   adapter success/error code alone.
8. Only after authority is known, clean witnessed non-live files, disclose failure,
   settle the operation, and emit its scoped terminal result. Committed success
   survives cleanup failure; retry cleanup emits no second save outcome.

Windows uses the existing native `FlushFileBuffers` on the staged source followed
by `MoveFileExW(REPLACE_EXISTING | WRITE_THROUGH)`, without delete-destination
fallback. The same primitive completes generation, witness and catalog bytes;
GDScript owns their transaction/recovery order. No native dependency, compiler,
ABI, DLL behavior or export configuration is changed by this increment.

## Reopen, cleanup and fault model

Recover before exposing catalog consumers or admitting mutation. Bounded schema
checks establish old/next identity and exact catalog agreement. Required current
generation lengths and digests must match before this publication/recovery
boundary admits consumers. Missing/corrupt authority or an undecidable revision
preserves evidence and blocks with an actionable retry/repair reason. Full
recognized-unavailable slot browsing remains Increment 3; recovery does not
hydrate owners or certify native loadability.

Only exact nonce files named by a valid witness may be retired. Cleanup excludes
**every** current catalog reference, rechecks the leased directory and ordinary
file identity, and removes only individual owned final/staged paths. It never
scans or removes unrelated ZIPs. If old is authoritative, candidate/staging is
unpublished garbage; if next is authoritative, the previous generation is retired.
Reopen retries these operations. Failed cleanup is retained in the witness and
carried into the next intent. There is zero intentional old-generation backup
retention. Unwitnessed files are preserved and never treated as slots. Fixed
catalog/intent `.staged` files are bounded, ignored on reopen, and overwritten
only by subsequent checked staging; they are never promoted during recovery.

The exact process inventory is `tests/save_publication_boundaries.json`: first
publication includes bootstrap, intent, candidate validation, generation rename,
catalog staging/replacement and resolution; overwrite adds retirement removal.
Fixtures stop immediately before/after the actual replacement/removal boundaries
and reopen in fresh owned Windows processes, including after OS catalog commitment
before SAVE acknowledgement. Sharing locks exercise real Windows replacement and
cleanup failures, alongside controlled write/short-write/readback/validation faults.
This establishes scoped local process-interruption behavior, **not** universal
power-loss, removable-drive, network-filesystem or physical-device guarantees.
The post-replacement checkpoint is immediately after the native call returns and
before SAVE reopens/classifies authority or acknowledges completion; it does not
claim instrumentation inside Windows itself.

## Presentation and remaining consumers

`publication_view.gd` complements candidate-only capture: scoped pending phases,
generation metadata/placeholder, truthful committed feedback, rejection retry,
cleanup warning/retry and uncertain-storage recovery. Its copy uses the existing
DATA `text-catalog-v1` pipeline (`content/text/save_publication.csv`), including
normal mod/loose precedence and selected-locale lookup; independent English
fallback keeps the recovery surface usable. No image or audio asset is warranted.
There is no qualified matching world-only renderer, so each published generation
keeps its own placeholder rather than inheriting an old image.

`tools/review_save_publication.ps1` opens the focused current-source review without
running the full assertion suite. Its extra controls and seeded overwrite are
explicitly controlled fixture setup. The review yields to the normal quit/recovery
surface and supports cancellation. `-SmokeTest` uses simulated control handlers
and closes automatically; neither path certifies physical keyboard/controller
testing. The direct review uses disposable storage and compacts it after owned exit.

Increment 3 owns finished committed-slot enumeration/picker, rename/delete races,
quicksave policy/number allocation and load confirmations. IMP-023 owns exact
preflight-to-restore, owner linking, world geometry/placement, derived readiness
and Session Restored. Controlled character/movement/world/rules/package payloads
do not deliver native participants. Existing equipment/condition/NPC/corpse/
interaction and real MOD-runtime gates remain. Comprehensive qualification,
Windows exports, parent/user acceptance and M2 are separate outstanding gates.
