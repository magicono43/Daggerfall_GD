**Current P5 extension, 2026-12-03:** [Local audio and matching capture agreement](M2_LOCAL_PRESENTATION_CONTRACT.md) supersedes historical placeholder-only/non-spatial descriptions below within the same ordinary M2 scope. Synchronous owner-only capture still returns placeholder; ordinary publication awaits the held render/readback path. No completed cue/capture history is retained. Independent focused evidence is recorded in the P5 execution ledger; P5 user acceptance and parent/joint/comprehensive/export gates remain open.

# SAVE committed slots and player workflows

**IMP-023 Increment 3, 2026-12-01:** Stock title/pause pickers and quickload now
reach [checked usable entry](SAVE_COMPLETION_CONTRACT.md) for the bounded native
local profile. The exact issuing title layer retires; unrelated windows/holds
survive. A localized loaded notice follows committed success only. Required
completion failure remains covered with cleanup/recovery, never a false loaded
notice. See [targeted evidence](evidence/IMP-023-INCREMENT-3-2026-12-01.md).

**IMP-023 Increment 1:** [Authoritative preflight](SAVE_PREFLIGHT_CONTRACT.md)
now replaces generic controlled-provider native success. CORE defers the exact
request to SAVE and requires its matching retained handle, clock and recovery
disclosure before confirmation. Existing manual/quick policy and stock consumers
remain. A pre-cleanup `reconstruction_unavailable` guard prevents even validated
input from replacing a session while reconstruction is unavailable. Earlier
controlled-success examples below describe the historical IMP-022 seam; current
fixtures use actual native preparation or verify forged-attestation rejection.

**2026-12-01 text repair:** The [repair/qualification ledger](evidence/IMP-022-MOD-SUPPORT-REPAIR-2026-12-01.md)
records the user-authorized response to the focused mod review and the specifically
authorized Windows debug/release export scope. Existing acceptance and real-owner
readiness limits remain unchanged.

IMP-022 Increment 3 extends the [capture contract](SAVE_CAPTURE_FORMAT_CONTRACT.md)
and [publication protocol](SAVE_PUBLICATION_RECOVERY_CONTRACT.md). Its execution
and remaining gates are recorded in [the Increment-3 ledger](evidence/IMP-022-INCREMENT-3-2026-11-30.md).
This is a native selection/transport/confirmation consumer, not IMP-023 owner
reconstruction, native room loadability, parent acceptance or M2 acceptance.

## Authority, discovery and compatibility

`StartupStorageOwner.publication` remains the sole catalog owner beneath the
original leased root. Recovery validates bounded catalog/witness authority before
discovery. An undecidable, malformed, unsupported or inaccessible authority is an
index/storage failure, never an empty collection. A missing or damaged referenced
generation is instead a recognized unavailable slot. It does not hide healthy
slots or authorize loading damaged bytes.

`discover(picker_scope, refresh=true)` returns detached root/scope/revision,
character groups, exact generation rows, availability/reasons, warnings and
diagnostics. It refreshes authority and availability on open, explicit refresh and
completed mutation. External edits require refresh/reopen. Only catalog references
produce rows; staged/orphan ZIPs are diagnostic candidates. Duplicate character or
slot labels never merge identities. Dated rows sort newest first, unknown dates
last, with numeric character/slot/generation ties. The title chooses the newest
group; living Load defaults to the current character but permits other groups.
Save restricts its projection to the current character.
An empty current-character group remains visible as session context, even when
other characters have saves; it contributes no catalog slot or load target.

Discovery probes the bounded native manifest and hashes each referenced file
without decoding owner payloads or images. It is an availability projection, not
authoritative format/content/owner preflight. Selection and target checks use the
owner's slot/generation indexes and detach one reference. Full copies belong to
explicit browsing and atomic next-revision construction. The selected transport
rechecks the authority digest and exact file; preflight and the replacement
boundary revalidate it again. No older/newer fallback is permitted.

Capture still writes strict `generation-manifest-v1` metadata and the same bundle
format. Catalog display loss uses bounded fallback names, unknown dates/location
and unknown game time while preserving the authoritative reference. Rename is a
catalog display overlay; the original bundle and captured metadata remain intact.
The load consumer must present the catalog label and decode the original snapshot.

## Catalog and witness versions

Existing `save-catalog-v1` files remain readable. First new commitment upgrades to
`save-catalog-v2`, adding canonical decimal `sequence`, the monotonic high-water
mark for SAVE slot/generation allocation. All other fields retain their v1 shape.
Allocation uses decimal uint64 arithmetic, never labels, floating point or paths.
New slots and generations receive distinct values; overwrite preserves its slot.
Reservations burn identities in the owner lifetime; committed sequence and witnessed
old/next allocation prevent reuse across reopen. Exhaustion rejects safely.

Publication retains readable `save-publication-intent-v1` witnesses. Catalog-only
rename/delete use `save-publication-intent-v2` with the same five fields and an
empty `candidate` dictionary. Recovery validates a single allowed metadata/removal
change, quick-field coherence, monotonic revision/sequence, and exact old/next
agreement. There is no dummy generation. Older binaries reject unsupported v2
authority rather than migrating or discarding it. This is pre-release compatibility;
no stable-release migration promise is inferred.

Rename changes only `metadata.slot_name`; unchanged names are no-ops. New/rename
share the nonblank, at-most-256-character validator; duplicate labels are allowed.
Delete commits catalog removal first and clears a matching designation to `"0"`
without resetting its number. Only witnessed owned files/staging partners are
cleaned, excluding every live catalog reference. Cleanup failure retains logical
removal and a retryable warning. Retry is housekeeping, never a second terminal
operation or resurrection. Outstanding retirement carries forward under existing
bounds. Unrelated data are preserved; no undo, automatic backup or forensic-erasure
claim is made. Revision/generation checks reject stale writes and confirmations.

Management runs through `core.saves.manage(identity, revision, action, label)` and
the same storage exclusion/recovery/settlement owner as publication. Uncertain
commitment retains the lease and pending operation until `retry_recovery()` knows
authority. Admission rejects CORE/save conflicts. Stock capture eligibility and
unsupported native-owner gates are unchanged.

## Quicksave and session policy

Under [IMP-038](SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal),
settled jobs, claims, recovery and History follow normal policy. Show
waiting for admitted synchronous delivery, then its terminal outcome.
Only actual commitment updates the selection or quick designation.
Restore focus to the selected row after failed overwrite. The original
slot, number and digest survive. Use `save-slots/result.committed` and
`result.loaded` for success. Keep a restored question on top.

DATA domain `save.policy`, resource `policies`, record `native`, uses the
`save-policy-v1` adapter and capability `data.save-policy-v1`. The complete value is
`{schema, quicksave, prompt_manual, prompt_quick, provenance}`. `quicksave` accepts
`default` or `append`; prompt values are independent Booleans and provenance is
required. Shipped defaults are default retention and both prompts enabled.
Normal validated mod add/replace/patch and loose override precedence apply.
CORE activates and detaches the resolved policy once per new session; repeated
activation for that scope cannot mutate it. This is DATA configuration, not a
UI toggle or an implemented MOD script runtime.

Default quicksave creates a designated slot on first success and replaces it
thereafter, preserving a renamed label. Append creates a distinct numbered slot
per success and advances its durable decimal number from 1 only on commitment.
Payload reference, designation and number share one revision. Failed publication
changes none of them. Deleting earlier slots preserves number/designation;
deleting the designated target gives missing-target feedback with no promotion.
Switching to append starts a distinct next numbered slot; switching to default
replaces the current designation or creates one when absent. Retained older slots
remain ordinary browsing/deletion choices, with no automatic pruning.

Configured quick actions use existing fresh-press/context/arbitration logic.
Simultaneous quicksave/quickload rejects both; repeats/handoff presses cannot leak
through menus. Busy requests reject without queuing. Quicksave uses the same
capture/publication gates as manual save and reports success after commitment.

## Native selection and CORE confirmation

`core.saves.load_selection(identity, revision, origin)` captures
`native-load-selection-v1`: exactly `{schema, root, revision, reference, origin}`.
Origin is `manual` or `quick`; quickload resolves only the current character's
designation. No designation never falls back to a sorted row or older save.
The exact selection is submitted through ordinary `SessionLifecycle.request`.
Stock providers still reject unavailable native restore support.

A successful native preflight provider must return `native_selection` equal to
the captured selection. Mandatory provider validation precedes any discard prompt.
CORE verifies the selected authority/generation at preflight completion and again
immediately before replacement. Controlled providers qualify this consumer seam;
they do not supply shipped hydration or bypass the future authoritative decoder.

Default living loads prompt after successful preflight. Validated session policy
can suppress manual and quick prompts independently. Title has no living progress
to discard. Owner-approved visible recovery is returned as bounded
`recovery_consequences`: `{owner, policy, text}` values. Consequences appear in the
discard prompt, or a cancellable disclosure phase when no discard prompt applies.
The ordinary UI's reading interval is 4–30 real-time seconds at 55 characters per
second, with Cancel first and an optional Continue action. It then advances the
same request automatically; no separate recovery acknowledgement is required.
This is presentation pacing, not a preflight timeout or gameplay advancement.
Routine disposable-cache rebuilds need no consequence entry.

Cancellation/failure before replacement preserves the living session and releases
only the operation's holds. Replacement disables cancellation and retains normal
safe cleanup/recovery. No automatic save occurs. `Session Restored` remains gated
by actual IMP-023 owner reconstruction/linking/readiness, never selection or consent.

## Presentation and qualification limits

Title Load and pause Save/Load open the ordinary picker. Its coherent existing
palette, wrapping actions, bounded scroll list, character IDs, selected metadata,
local offset/date and game time distinguish duplicate labels. Delete/overwrite
confirmations capture exact identity/revision and show disambiguating metadata.
Safe Cancel focus, name entry, Back/Retry, unavailable rows, pending authority and
cleanup retry stay reachable. Selection survives cancellation/recoverable failure
only while valid; a changed generation requires fresh selection.
Successful New Save/overwrite selects its exact committed result. Cancelled loads
replace pending copy with the actual CORE outcome. Control callbacks also bind
the rendered generation; retired controls and controls covered by Quit cannot
authorize a newer prompt. Compact layouts preserve physical text/control size
under the project's canvas stretch rather than shrinking the whole interface.
Load groups use ordinary Previous/Next buttons with the current character and
group index; these follow the existing controller Confirm route and ignore held
repeat. Save remains scoped to the living character, including an empty group
before its first committed slot.

`save_slots.csv` publishes replaceable text through the existing text catalog with
normal mod/loose/locale precedence and independent English recovery fallbacks.
`save/presentation.gd` consumes literal text, line breaks and the existing typed
`string:plain` references. `details.metadata`, `details.identity`,
`details.real_time`, `group.caption` and `load.operation` declare their exact
required references in the catalog. Values are inserted once as literal text;
names containing braces, percent signs or markup never become templates or IDs.
Unsupported controls or incompatible/missing references recover a complete
independent fallback, including the selected character/slot/generation.

`unknown.*`, `result.*`, `load.*` and `capture.*` keys cover unknown fields,
ordinary save outcomes, native confirmation/disclosure and candidate-only copy.
Outcomes use owner `kind`/commitment plus the captured management action, never
English-reason matching. The picker/publication surface retains owner diagnostics
in tooltips; recovery consequences remain the responsible owner's supplied text.
Discovery's detached `unknown_fields` row array and `unknown_label` group flag
identify display loss without treating a valid literal player name as a sentinel.
They are transient projections, not durable catalog/bundle fields. Existing
English projection fallback labels remain compatible with callers.

No new sound or art is warranted for these controls. No matching world-only preview
producer is qualified; every generation uses a truthful placeholder, with no older
image inheritance, menu/HUD screenshot or eager image decoding.

Focused maintained owner/UI checks and changed Windows protocol courses were
authorized by their issued implementation assignments. The 2026-12-01 repair
assignment explicitly authorizes and completes focused IMP-022 editor checks and
both Windows debug/release export qualifications; see its ledger for exact scope,
inputs, results and controlled-provider limits. Other comprehensive feature/project
qualification, broad regression/stress/platform matrices and additional export
checkpoints remain **deferred, awaiting explicit user instruction and authorization**.
Native owners, real MOD runtime, IMP-023, parent acceptance and M2 retain their gates.
