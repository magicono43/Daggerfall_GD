**Current P5 extension, 2026-12-03:** [Local audio and matching capture agreement](M2_LOCAL_PRESENTATION_CONTRACT.md) supersedes historical placeholder-only/non-spatial descriptions below within the same ordinary M2 scope. Synchronous owner-only capture still returns placeholder; ordinary publication awaits the held render/readback path. No completed cue/capture history is retained. Independent focused evidence is recorded in the P5 execution ledger; P5 user acceptance and parent/joint/comprehensive/export gates remain open.

# SAVE settled capture and generation format v1

**IMP-038 Increment 1, 2026-12-27.** The [QUEST extension](SAVE_NATIVE_OWNER_CONTRACT.md#imp-038-native-quest-payload)
requires base format 2 for ordinary local writes. Historical component
and format 1 descriptions below retain their original scope. Private
DEV-014 candidates never enter player storage or catalog recovery.
[Increment 3](evidence/IMP-038-3-RECOVERY-2026-12-27.md) publishes
supported nonempty QUEST through ordinary manual and quick saves.
Presence and eligibility are independent. Only an admitted request can
wait for synchronous delivery. Keep the reserved intent and storage lease
without an owner snapshot or simulation hold. Recheck the original policy,
designation, target, owner scope and content on the next frame. Unsafe
activity, cancellation or changed authority cannot redirect the request.
Recheck eligibility after preparation as well.

The [mapped WORLD extension](SAVE_NATIVE_OWNER_CONTRACT.md) adds current
point and origin to the existing owner payload and revision fence.
The outer generation format and settled capture restrictions are unchanged.

**M2 P2 integration, 2026-12-02:** P2 adds typed, optional `save_prepare_capture({session}) -> Dictionary` before the settled fence. The actual MOVE owner may deliver already-performed activity/landing/crush custody through existing retry APIs; it cannot run physics, advance TIME, clear debt/history or release independent holds. SAVE rechecks the original CORE/provider/root, then uses the existing ready/alive/save gate and detached capture/publication protocol. See the
[P2 owner contract](M2_WALKING_PERSISTENCE_CONTRACT.md) for compatibility and the linked focused evidence.
This extends the accepted component scope without accepting IMP-024/M2 or
authorizing comprehensive checks/exports. Historical limitations below retain
their original delivery scope.

**IMP-023 Increment 1:** The [preflight contract](SAVE_PREFLIGHT_CONTRACT.md)
adds authoritative exact-generation decoding through the production SAVE/CORE
boundary, actual ITEM/TIME gates and private prepared input. Capture, bundle
schemas and unsupported-state gates are unchanged. Preparation supplies no native
reconstruction or entry readiness; stock missing owners still reject.

**2026-12-01 presentation repair/qualification:** The [repair ledger](evidence/IMP-022-MOD-SUPPORT-REPAIR-2026-12-01.md)
records shared catalog-resolved capture/publication metadata and candidate copy,
focused capture checks and the specifically authorized Windows debug/release
IMP-022 exported courses. Capture/format/participant schemas, owner validation,
matching-preview requirements and all native reconstruction gates are unchanged.
Historical deferred-export statements below describe their earlier scope; the
ledger records the completed named qualification, not wider readiness.

**Increment-3 consumer:** [Committed-slot workflows](SAVE_SLOT_WORKFLOW_CONTRACT.md)
allocate ordinary save targets, apply default/append quicksave policy and transport
exact committed references to CORE preflight. Rename overlays only the catalog
label; it does not rewrite captured bundle metadata, payloads or preview. Required
capture validators, canonical numeric projection, participant formats and native
owner readiness gates remain unchanged. A browse/probe result is not IMP-023
authoritative preflight or reconstruction.

**Increment 2 integration:** `core.saves.publish` now uses the
[SAVE-owned publication/recovery boundary](SAVE_PUBLICATION_RECOVERY_CONTRACT.md).
Candidate-only `capture` remains synchronous and uncommitted. During publication,
SAVE supplies the exact validated target rather than accepting the entry provider's
slot/revision authority; CHAR still supplies character identity. Original provider
target projections remain a candidate-only fixture seam. The owner payload schema,
display recovery, numeric domains and native readiness gates below are unchanged.
Before handoff, each owner validates both its original detached payload and the
reader shared canonical numeric projection; incompatible numeric representations
are rejected before publication. Encoding remains detached background work.

IMP-022 Increment 1 implements this boundary under approved GAD-01/02/03/04/11
and SAVE-001/002/004/005/006/007/010. Publication, catalog authority and native
reconstruction are **not** delivered by an encoded/validated candidate. See the
[execution ledger](evidence/IMP-022-INCREMENT-1-2026-11-30.md).

## Production composition and admission

`SessionLifecycle.saves` is a `capture_coordinator.gd` instance. The ordinary
session shell supplies its actual `StartupStorageOwner`, retaining the CORE lease
and selected root. No parallel root selector or filesystem catalog is introduced.
`capture(request)` is synchronous on the owning main thread. Manual and quick
requests use the same path and eligibility. Presentation remains independent.

The request has exactly `session`, `operation`, `mode` (`manual`/`quick`) and
`target`. `target` has exactly the leased `root`, `identity`, `catalog_revision`,
`expected_generation` and display-only `slot_name`. Identity contains canonical nonzero uint64 decimal
strings `character`, `slot`, `generation`; revision/previous generation permit
canonical zero. Labels never select a target. Root, session, revision and expected
previous generation are transient coordination context, not durable authority.
Increment 2 must replace the entry provider's target projection with its actual
serialized catalog/target authority and recheck it before publication.

The current CORE entry provider supplies:

- `save_target_context() -> Dictionary`: detached, read-only exact target context.
- `save_capture_boundary(session) -> Dictionary`: exactly
  `{ok: true, phase: "settled-owner-boundary-v1"}` only after **all** frame/owner
  work has returned at a complete boundary. It must reject unfinished world
  transition, activity, cadence consumer/partial interval, combat continuation or
  other work lacking a qualified durable continuation. A callback cannot turn a
  partial step into a complete one. No production cadence frequency is selected.
- `save_capture_profile(session) -> Dictionary`: declarations keyed by stable
  `base/<owner>` or `mod/<package>` identity. Each declaration contains exactly
  `owner` (runtime participant), `schema`, `required`, `recovery`, `metadata`.
  These runtime bindings must cover every enabled durable owner/content package;
  a future entry integration cannot omit one simply because it is unsupported.

Required base records are `character`, `movement`, `world`, `rules`, `time`,
`item`. SAVE supplies actual TIME/ITEM bindings and cannot replace those with
profile entries. The other four and enabled extensions need explicit providers.
The stock shell lacks those native participants and rejects capture with
`missing_required_owner`; a coherent full-game save is not claimed.

Each profile participant implements read-only `save_revision(session) -> String`,
`save_capture({session, identity}) -> {ok, payload, labels?}` and
`save_validate(payload) -> {ok, kind?, reason?}`. Revisions attest all durable
facts and relevant dependencies, including the source of labels; return them
without callbacks or mutation. Capture/validation must not change live state.
Validators accept detached data, check their own schema/content semantics, and
never hydrate or grant anything. Base `rules` must eventually supply actual RNG
and cadence state through their owners; the controlled participant is not that
delivery. CORE's entry provider is trusted composition, not a mod script grant.

**[R3, 2026-12-31](evidence/M3-PLAYTEST-02-R3-2026-12-31.md).**
With the full required native profile and active CORE capture fence,
SAVE can request intermediate ITEM, NPC and WORLD data directly
through the exact native owners' `collect_for_save`. The returned data
has no checkpoint or publication authority. The coordinator validates
both the detached original and the normalized copy through the same
owners, then checks links and the final revision fence. No handoff
before success. This removes a third validation from gathering.
Standalone exports still validate before return. Replacements and
other participants retain their existing capture interfaces.

**[R4, 2026-12-31](evidence/M3-PLAYTEST-02-R4-2026-12-31.md).**
CHAR can also supply an intermediate record under that fence when
the actual actor owner, DATA registry and RULE registry are stock,
the player has no required contribution sources or transformation
and all eight rational actor hooks select their exact stock methods.
Check again at collection. A builtin provider label alone is insufficient.
Otherwise use ordinary capture, including its initial validation and
callbacks. Each mandatory pass still derives every actor independently
with the selected providers and current operation checks. No cached
actor results or validation grants. Check metadata before using it.

**[R5, 2026-12-31](evidence/M3-PLAYTEST-02-R5-2026-12-31.md).**
Only after both held validations, use the same
[detached link inputs](SAVE_PREFLIGHT_CONTRACT.md#runtime-participant-declarations)
as preflight. Each pass owns its copies. Shared native records are
recursively read-only. Replacement participants still receive independent
full copies. Keep whole-snapshot, worker and readback checks unchanged.

**[R6, 2026-12-31](evidence/M3-PLAYTEST-02-R6-2026-12-31.md).**
For the exact native WORLD collector and M2 layout provider, the owner
may bind one marker reader for the two synchronous checks. DATA must
reselect the block, reopen the classic file and verify its identity and
digest on each read. Only identical registry, content ticket, winner,
bytes, mapping and annotation allow reuse of a detached classic RDB
marker projection. Recheck each declaration, role, transform, payload
guard, appearance and saved source independently. Release on completion
or rejection. No reuse for another capture, authored blocks, replacement
validators or preflight. ITEM inputs still end with each individual pass.

CORE checks ready/alive/safe/current state, lifecycle notification/replacement
exclusion and existing save restrictions, then acquires only `save:capture`'s
simulation/input token. Concurrent/reentrant capture and session replacement
reject. TIME's actual `capture_payload()` rejects scheduler/due-owner and other
unsupported/unsettled states. Actual `core.items.persistence.capture(provider,
session)` preserves equipment, condition, corpse, interaction and pending-owner
gates. No private owner store is copied by SAVE. ITEM returns a transient revision
and detects validation-time mutation; SAVE checks that revision after other
participants. Entry identity/root, CORE state, DATA ticket, owner revisions and
TIME are checked again before handoff. Trusted participant side effects are
contract violations, not generic rollback transactions.

Payloads and labels are bounded and deeply detached before releasing the token.
The result's separate transient `context` retains the exact originating request;
it is not included in the durable snapshot or generation manifest.
Release cannot clear another requester's pause/input/save restriction. Later
mutation and TIME advancement cannot alter the returned snapshot. A stale target
is rejected without retargeting. Current publication work is scoped to its actual in-flight request and exact
catalog target. Candidate-only capture is a read-only projection and retains no
completed-request set or lifetime operation cap; it may be requested again. Stale
publication is still rejected by current catalog revision/generation checks. The capture review
button creates a new press operation while retaining its original exact target.

## Durable snapshot and owner numbers

The snapshot has `identity`, `metadata`, `compatibility`, `records`. Records have
`schema`, `required`, `recovery`, `payload`. Metadata contains the character name
from CHAR, slot name from SAVE's validated target context, optional known location from WORLD, absolute
`utc_unix_ms` as a canonical decimal string, and the exact encoded TIME record
as `game_clock`. No earlier-generation label/image is consulted. The timestamp
is sampled after coherent collection; it is not a commitment outcome.
Capture/encoding require complete valid display metadata. Reading uses SAVE's
explicit `display-unknown-v1` policy when only names, real-world date or known
location are unreadable/missing: preserve payload availability, show unknown
fields and retain a recovery disclosure. Missing display clock is derived from
the validated TIME payload; a provided conflicting clock still rejects as
`metadata_mismatch`. No fallback metadata comes from another generation. The
absolute real instant is a positive canonical signed-int64 millisecond string;
an out-of-domain/unreadable instant becomes unknown on read rather than
overflowing UI conversion. These projections never restore gameplay facts.

ITEM uses `item-state-v1` unchanged: typed uint64 decimal IDs/counters and its
existing exact integer accounting/quantity domains. TIME owns the additive
`calendar-clock-json-v1` projection, with the same seven fields as
`calendar-clock-state-v1` except schema and decimal-string `timestamp`.
`decode_payload()` validates canonical 0..9,223,372,036,854,775,807 before converting
to TIME's native integer and invoking its existing snapshot validator. This is
transport validation, not a new restore participant or a scheduler migration.
Metadata and the TIME payload must agree. Native full-range TIME transport does
not broaden any ITEM collection clock/source or activity support domain.

Compatibility preserves the actual ITEM DATA/RULE/provider projection, including
resolved values/identity/contributor provenance signatures from existing owners.
As of [playtest R](evidence/M3-PLAYTEST-02-R-2026-12-31.md), DATA may
reuse the finished ITEM resource digests within one locked publication.
Compute on first demand, return detached copies and release on disposal
or replacement. Never reuse a candidate, ticket as durable identity, or
any prior game's owner facts. ITEM still resolves RULE and money providers
and checks compatibility on capture and preflight.
No whole-catalog point-query copy is added. Other participants retain their
own required compatibility/provenance in their schema. The controlled character,
movement, world, rules and mod payloads do not establish those real integrations.

## ZIP and bounded JSON profile

`generation_bundle.gd.encode(snapshot, contracts, optional_preview)` returns
`encoded_candidate`, bytes, manifest and disclosures with `committed: false`.
`decode(bytes, contracts, compatibility, expected_identity)` and bounded
`read_file(...)` return a validated **candidate**, never a load/catalog entry.
Encoding/owner validation currently run on the main thread after capture; there
is no invented worker framework. A future worker may consume only detached data;
owner validators, scene/render access and UI remain on their owning thread.

The writer produces deterministic ZIP32 STORE entries, sorted by ASCII path,
with fixed DOS date/time, CRC32 and no archive comments/extras. The reader accepts
this declared profile only: no compression, encryption, data descriptors,
ZIP64, multi-disk, external attributes/symlinks, directories or undeclared entries.
It validates the complete central/local directory layout before slicing data.
Offsets must describe contiguous, nonoverlapping local entries, with matching
names, sizes, method, flags and CRC declarations. Duplicate paths reject before
interpreting the manifest. Nothing is extracted to the filesystem.

Bounds are 64 MiB archive/aggregate stored bytes, 128 entries, 16 MiB per entry,
160 ASCII characters per path. Only lowercase `a-z`, digits, `.`, `_`, `-`, `/`
are allowed; empty/dot/traversal components, trailing dots, absolute paths,
backslashes, drive syntax, mixed case and non-ASCII reject. `read_file` checks
file length before allocating the input buffer. Archive bounds also bound
expanded bytes because compression is unsupported in this version.

`bounded_json.gd` performs a complete bounded grammar pass **before** invoking
Godot's allocating JSON decoder. It rejects invalid UTF-8, duplicate decoded
object keys (including escaped aliases), excessive nesting/tokens/containers,
malformed numbers and unsafe exact-number domains. Limits: 32 levels, 4,000,000
values across the manifest and decoded owner records, 65,536 entries/container,
1,024 characters/key, 65,536 characters/string, 64 characters/number. Escaped
string lexical length is bounded before decoding individual string tokens.
The whole input is bounded before UTF-8 conversion. No object/capability/WeakRef,
NodePath, callable, engine identity, cyclic graph or transient UI state is plain
durable data. Owner schemas still validate ordinary strings and semantics.

**R2, 2026-12-31.** During a single decode the scanner locates escapes
and raw control characters with a forward cursor. Only a complete,
in-limit string ending before either may skip the escape walk. Compare
decoded keys in both cases. Canonical integers with at most 15 digits
fit exactly after sign and leading-zero checks. Longer and fractional
tokens still require exact writer inversion. Derive the floating bound
from the integer constant to include both endpoints in Godot 4.7.2.
Each plain-data traversal shares a private ancestor stack and counts
each occurrence of a shared subtree toward its budget.

JSON keys sort deterministically; integral numbers normalize to exact integers,
nonintegral numbers use Godot's full-precision round-trip form. The reader
requires the writer's canonical numeric spelling, rejecting decimal fractions
that could round into valid-looking exact integers. JSON numeric domains are
finite ±9,007,199,254,740,991; wider owner domains need explicit strings as above.
Integral `1.0`/exponent alternatives are not this profile's canonical encoding.

## Manifest, validation and optional policy

`manifest.json` identifies native format `daggerfall-gd-generation`, base format
`"1"` (pre-QUEST) or `"2"` (required QUEST), manifest schema `generation-manifest-v1`, exact identity, metadata,
compatibility, participant declarations and preview declaration. Each record at
`base/<owner>.json` or `mod/<stable-package>.json` declares independent `schema`,
`required`, `recovery`, path, decimal byte count and SHA-256. Base format and mod
payload versions are separate. There are no invented legacy migrations: an
unsupported base/participant version rejects distinctly from missing required
data, corruption, malformed JSON, owner failure and unavailable content.

Current contracts map identities to schema, required classification, owner
validator and optional recovery policy. A current required contract cannot be
removed or downgraded by an archive declaration. Required payloads need matching
CRC, size, digest and owner validation. Validator inputs are detached so their
mutation cannot change accepted decoded records. Validators perform no live
state application; outgoing state and source bytes remain unchanged on rejection.

An optional owner failure is recoverable only when its declared nonempty policy
matches the current responsible owner contract. Capture may explicitly omit such
a payload (`null` in the detached candidate; absent ZIP entry), preserving its
declaration and visible disclosure. No dummy gameplay payload or baseline
replacement is invented. Missing required mods never silently disappear.
`disclosures` retain participant/policy/reason for later SAVE-005 confirmation.

Optional `preview.png` declares exact generation identity, size and SHA-256.
The encoder accepts only an explicit `{identity, world_only: true, png}` context
from a matching capture producer; stale identity or overlay-inclusive input
records absence instead of stamping the current generation onto arbitrary bytes.
PNG input is bounded to 256 KiB and 320×200 before image allocation; the chunk
walk checks CRCs and permits only 8-bit IHDR/PLTE/tRNS, bounded single-byte sRGB,
IDAT/IEND, rejecting extra
IHDR, animation, compressed ancillary metadata and invalid lengths. A present
matching preview can be transported; corruption/missing/mismatch uses an empty
preview plus disclosure, never another generation's image. Native pixel decode
failure is handled by the view as a placeholder. Unsafe archive structure still
rejects even if it involves a preview.

Synchronous owner-only capture supplies **absence**: an arbitrary recent
framebuffer cannot prove a world-only frame matching this boundary. Ordinary P5
publication now uses the held matching producer documented above.
It neither hides current UI nor advances simulation to obtain a thumbnail. The
focused `capture_view.gd` displays names, local real time, saved game date/time,
location and placeholder, with scoped failure and truthful candidate feedback.
It accepts matching bundle PNGs for presentation; no new bitmap/audio assets or
notification sounds are needed. It uses existing Godot UI/theme conventions and
does not implement the Increment-3 stock slot picker.

## Remaining owners and phases

Increment 2 owns unique candidate files, staging validation, catalog replacement,
Windows interruption/reopen/recovery, conflict authority, cleanup retry and one
committed outcome. Increment 3 owns committed enumeration, rename/delete races,
quicksave designation/numbering/policies and the stock load confirmation/picker.
IMP-023 owns exact-generation native preflight-to-restore, early context, real
object/owner links, geometry/placement, derived state and Session Restored.
Equipment/NPC/corpse/interaction/condition and other absent enabling participants
remain explicit gates. Later comprehensive verification/Windows debug/release
exports and M2 integration/acceptance are **deferred, awaiting explicit user
instruction and authorization**. Increment-1 checks cannot close those gates.

## IMP-026 Increment 4

The existing WORLD pile record may also contain `exterior` with
`host`, `point`, `town`, `version` and, for terrain support, `bed`.
The same frame and saved route must reproduce the point. Older records
use their existing layout, position and saved home. Validate current
placement and support independently. Keep decimal millisecond timestamps,
the original discovery pages, grants, labels and notebook, and the normal
detached capture fence. No inactive flags, contact cache or recovery
ticket enter [owner state](SAVE_NATIVE_OWNER_CONTRACT.md#world-continuation-imp-026-increment-4).
