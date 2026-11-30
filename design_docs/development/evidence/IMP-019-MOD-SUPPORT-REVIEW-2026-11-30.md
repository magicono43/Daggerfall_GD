# IMP-019 mod-support review — 2026-11-30

**Historical review: four findings, one P1 and three P2. Production repairs were
not yet authorized or performed when this review finished.** Review scope is all four delivered IMP-019 increments and supporting
enemy presentation/catalog work. Existing increment acceptances remain intact;
this review does not accept Increment 4, parent IMP-019 or M2.

The subsequent user-authorized repair is recorded in
[the repair ledger](IMP-019-MOD-SUPPORT-REPAIR-2026-11-30.md). The original review
audit remains historical. During the repair an accidental rerun of the old
standalone schema probe overwrote `malformed-fallback-result.json` and
`additional-direction.json` in the ignored review root with after-edit results.
Those two current files must not be treated as original reproduction evidence;
their original/current hashes are retained in
`.runs/imp019-mod-repair-2026-11-30/review-artifact-overwrite.json`. The original
full publication reports, consumer reports, stderr and reviewed captures remain
intact and independently establish F1/F2. Subsequent repair checks use isolated
roots. The old audit's two affected hashes are deliberately not rewritten.

Started **11:31:37 EST (UTC−05:00)** at clean HEAD
`c5d9fb7` (full revision in the audit). The user explicitly invoked
`review-mod-support`. The initial estimate was 45–90 minutes, revised to 10–15
minutes remaining after targeted probes. External classic/reference sources and
the user's active mods/settings remain unchanged.

## Findings

### F1 — P1: malformed fallback bypasses validation and reaches committed content

`scripts/data/first_person_visuals.gd:33` calls `.has("fallback")` on the referenced
profile before checking its type. A profile with `fallback:"target"` and
`profiles.target:false` raises a GDScript error. That error does not produce a
nonempty validation reason: `definition_registry.gd` continues as if record
validation passed. Reference validation then calls `.get()` on the same boolean
at line 69 and also aborts without reporting a reference issue.

**Actual publication reproduction:** a disposable normal mod package replaced
`av.first-person:profiles#stock`, with a valid classic profile named `broken`,
`broken.fallback:"target"`, `target:false`, and `sources.natural:"broken"`.
The full current startup composition reported preparation successful, committed
to the main menu, published content ticket **2**, and returned the boolean in the
active definition query. Four captured script errors came from record/reference
validation during preparation and commit-time re-preparation. This is not merely
a standalone schema result. An ordinary unrelated invalid sway amplitude rejects
correctly, so the reproduction isolates the exceptional fallback path.

**Consequence:** malformed selected mod data can be reported as validated and
published, bypassing required configuration recovery and leaving invalid consumer
state. Stock content itself is unaffected.

**Smallest correction:** validate every nested profile as an object before any
cross-profile dereference, then validate fallback compatibility against typed
profiles. Add a maintained negative normal-publication test for scalar fallback
targets and ordering. Adapter exceptions must not count as successful validation.

Evidence: `.runs/imp019-mod-review-2026-11-30/malformed-published/review-result.json`,
its archived package inputs and stderr; `schema-fixed-harness.stdout.log` and
`malformed-fallback-result.json` isolate the actual contribution application path.

### F2 — P2: additional combat directions cannot have matching first-person bindings

Approved [COMBAT-003](../../design/systems/COMBAT/COMBAT-003.md) explicitly permits
additional directions with matching animations and mappings. The player schema
accepts up to 64 stable direction IDs, and normal input/admission uses that set.
However, `data/first_person_visuals.gd:44` and `:96` require exactly the stock six
directions plus idle for classic, sprite and model bindings. A matching additional
key is rejected. The AV consumers then index the admitted direction without a
missing-binding check (`av/first_person_visuals.gd:96`, `:129`, `:154`).

**Reproduction:** a real package successfully published player direction
`up-left`, its angular mapping and its physical swing modifier. Adding the
corresponding classic visual direction fails validation with “Complete direction
map required.” With the successfully published seven-key optional model profile,
a controlled read-only COMBAT projection carrying `up-left` raises an invalid-key
error in the actual AV consumer. Gameplay mutation was not simulated by that
projection; the normal package publication and consumer failure were separately
observed.

**Consequence:** modders cannot complete the promised matching-animation path.
Optional missing art also produces a script exception instead of attributable
omission/fallback.

**Smallest correction:** support bounded stable authored direction keys in the
presentation maps and explicitly handle an unmapped owner direction. Preserve
COMBAT's admitted identity and marker; do not substitute a gameplay direction.
Cover a newly added direction through publication and actual owner/AV delivery.

Evidence: `additional-direction.json`, `valid-published/review-result.json`
(`additional_direction_published:true`, `extra_direction_errors`) and stderr.

### F3 — P2: shared model asset makes authored FOV depend on first use

`av/first_person_visuals.gd:151` rebuilds the view only when the asset reference
changes. The camera FOV is set only by `first_person_model.build()`. Therefore two
valid profiles using the same immutable model resource cannot independently apply
their declared FOVs, although their clip/placement selection changes normally.

**Reproduction:** a real package published two dedicated hand profiles referring
to the same validated `animated-view-glb-v1` export, with right FOV **60** and left
FOV **90**. The actual AV consumer, driven by a controlled hand projection, showed:

| Selection | Authored FOV | Camera FOV |
| --- | --- | --- |
| Right first | 60 | 60 |
| Left using shared asset | 90 | **60** |
| Left after explicit presentation retry | 90 | 90 |
| Right after left | 60 | **90** |

**Consequence:** valid profile customization is ignored according to selection
order. This is a consumer-cache defect, not an unsupported FOV range or GLB feature.

**Smallest correction:** apply the selected profile's FOV independently of the
shared mesh cache, or otherwise include all viewport-dependent configuration in
its realization identity. Test alternating profiles sharing an export.

Evidence: `valid-published/review-result.json` (`right`, `left`,
`left_after_retry`, `right_after_left`). This probe used actual DATA/MOD and media
publication; its hand/source projection was controlled, not an ITEM/session test.
An independent rendered run (`valid-rendered/review-result.json`) reproduced the
same FOV values and the additional-direction exception. Its right-60 and
left-expected-90 captures have identical SHA-256; the left-after-retry-90 capture
differs and visibly shows the changed framing. The latter two were inspected.
Their startup-screen underlay is a disposable consumer-probe backdrop, not a claim
of a playable New Game workflow.

### F4 — P2: enemy source preference has no promised customization path

Approved [RULE-012](../../design/systems/RULE/RULE-012.md) requires the
weapon-versus-natural preference policy to be moddable through supported validated
policy/parameter definitions or an explicit selection hook.
`combat/physical_settlement.gd:170` always calls the fixed
`physical_hit.prefer_natural()`. The strict physical policy schema has no selector,
and the declared physical hooks cover weapon hit/damage adjustments only, after
this source choice. No alternative selection-policy call exists in the owner.

**Evidence:** the pure baseline chooses natural range `[12,12]` over an equipped
weapon range `[3,6]`. A diagnostic attempt to express `source_preference` is rejected
by the closed schema; that field is **not an existing API**, and rejection alone
is not the defect. The finding is the source-inspected absence of either promised
extension mechanism. Changing weapon damage or disabling natural components to
force a choice also changes other mechanics and is not an independent preference
override.

**Smallest correction:** expose an explicit validated preference policy or the
specified owner-attested selection hook, retaining strict stronger-average/tie
behavior as the default. Selection must still precede material checks and must not
create a hidden second attack or alter player hand choice.

Evidence: `source-preference.json`, current physical policy schema, source capture
and declared hook inventory. Alternative live NPC selection was not claimed to
be tested, because that customization boundary does not exist.

## Reviewed paths and positive evidence

| Area | Traced customization and result |
| --- | --- |
| Admission/input/timing | DATA added/replaced profiles, stable directions, explicit gesture mappings, source preparation, captured frame/marker timing, formula output bounds and owner attestation. Existing player 314 + 6 relaunch evidence reused within matching source scope; F2 concerns its AV consumer. |
| Contact | Source/direction profile mapping, declared fallback, reach/radius/cap, native component contacts, stable dedup/order, discrete samples, wall stopping and retained handoffs. Supported finite geometry and technical roster bounds are explicit. Existing player/contact evidence covers normal publication and loose precedence. |
| Physical numeric/settlement | Explicit material/rank maps, ordered natural components, creature factors, minimum/critical/backstab policy, phase references/frequency and RULE-015 hit/damage hooks. Actual CHAR/ITEM mutations, retry retention and no AV replay are delivered interfaces. F4 identifies a separate missing source-choice extension. |
| First-person/feedback | A fresh normal package published the shared animated model, dedicated profiles and additional gameplay direction. Existing matched 125/136 evidence covers sprite/model/audio/blood publication, custom anatomy identity, live stock preferences and gameplay RNG separation. F1–F3 expose cases absent from those tests. |
| Force | Explicit coefficients, resistance, bounds/decay and stronger/replace combination flow through the NPC movement owner; body weight is CHAR-owned. Source inspection plus matched maintained proposal/owner evidence supports the bounded delivered path. No arbitrary direction/stagger/collision-damage interpreter is claimed. |
| Enemy art/catalog | Normal image/profile/appearance publication, reference checks, source/palette identity, stable male/female selectors, package/loose precedence and scoped immutable resources. The catalog audit's 21 hashed files still match; its 289/295 and current 11-check preview evidence are reused. |

Fresh controls accepted a valid sway override and rejected an out-of-range sway
override through `definition_registry.apply_contribution`. Fresh scene probes
used normal package discovery, capability checks, complete adapter composition,
source selection, candidate validation, actual menu commitment and active queries.
The probes intentionally captured the reported engine errors; their process exit
zero is **not** a claim that the feature passed. Two early disposable harness
parse/launch failures were corrected and retained separately; they are not product
findings.

### Evidence freshness and scope

- Review HEAD is recorded with hashes of 34 selected production files. Production
  files were unchanged throughout this review.
- The later player-attacks report `verification-headless-6c18b6a4e4cc49a08689bdf5d1c4a612`
  matches **33/34** selected hashes. Its only selected later change is the enemy
  visual DATA adapter, independently covered by the catalog follow-up. This is
  scoped reuse, not a new 314-assertion run.
- The Increment-4 rendered owner report
  `physical-review-501d51e295ba481899823ea463f67969` matches **40/46** recorded
  changed/new inputs. Six later catalog/startup/review-tool changes are listed
  in the audit and covered by the catalog follow-up; gameplay/AV/force owners and
  their definitions match. The independent headless peer is
  `physical-review-336c2f2e5134410c8c6750fe99a6e18c`.
- Increment-3 numeric evidence and later physical caller evidence remain historical
  qualification for their named source versions. Pure numeric/data hashes are
  checked separately in the audit; later AV event fields do not convert an older
  full report into a complete rerun of current files.
- The catalog follow-up audit, including all 21 recorded changed files, matches
  current content byte-for-byte. Its prior gallery-only freshness limitation is
  preserved rather than erased.

This review did not launch the prior regression suites again, a combined
qualification matrix, a full classic/dungeon corpus sweep, broad stress/performance
or platform tests, or Windows debug/release exports.

## Supported limitations and remaining integration

Native combat/impulse SAVE remains explicitly unsupported; no false snapshot or
restore support was found. Actual MAGIC/form/cast/bow/projectile, corpse/loot,
quest, full WORLD entry and flight/swim/fall owner integrations retain their
existing gates. The enemy catalog prepares art/selectors and does not invent
canonical enemy mechanics. Transform animation is supported; skins/morphs and
skeletal animation remain the recorded unsupported/future capability. Staged
trusted callables do not qualify a complete Luau/trusted-script mod runtime.

Closed schemas, supported body/route categories, bounded geometry and resource
budgets are not defects merely because they are not arbitrary. New direction
bindings and source preference are findings because the approved specifications
explicitly promise those extension points. Broader direction/stagger or collision-
damage policies are not claimed delivered by this bounded implementation.

The four findings await a separate repair instruction. Existing acceptance records
are preserved; no parent/milestone or comprehensive-check readiness is granted.
Changes from this review are evidence/progress documentation only, with disposable
probe sources and preserved logs under `main_project/tests/.runs/imp019-mod-review-2026-11-30/`.

## Cleanup and audit

All owned probe processes returned before cleanup. Three roots containing
disposable storage were archived and their ZIP contents independently hash-verified,
then **30 files / 280,687 logical bytes** were removed. Six exact roots, including
empty harness/probe storage locations, were checked; no disposable payload remains.
Probe source, package/asset inputs, expected-error and harness-error logs, compact
results, source identities and the three rendered captures remain. No copied
project/build or dependency installation was created.

Two initially overlarge probe reports redundantly embedded complete definition
snapshots. They were reduced from 267,820,613 total bytes to 4,777 bytes, retaining
the relevant outcome/identity/error fields and original report SHA-256/length in
`compacted_from`. This is evidence compaction, not a corrected product outcome.
The later rendered report was compact at creation.

The metadata-only final `.runs` sample is **18,646,613,623 logical bytes / 152,432
files**. Allocated storage was not measured. The largest unrelated older roots
remain protected; no broad content scan or deletion was performed.

The [compact machine audit](IMP-019-MOD-SUPPORT-REVIEW-2026-11-30.audit.json) binds
findings, source hashes, fresh/reused reports, inspected captures and cleanup
receipts. Production `main_project` Git changes remain empty. Documentation is
uncommitted for the user's review.

Review, evidence and cleanup completed **11:54:56 EST (UTC−05:00)** on
2026-11-30, elapsed **23 min 19 s**. The four findings remain open; no production
repair, comprehensive checkpoint, export or acceptance was performed.
