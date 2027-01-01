# Definition publication — IMP-005 increment 3

**Mechanism obstruction, 2026-12-22.** See the [repair evidence and examples](../../../design_docs/development/evidence/PH-MOVING-REMAINS-2026-12-22.md).
The optional v1 `enemy_obstruction` accepts `pass` (default) or `block`
on a MOVE mechanism policy. The optional v1 LOC profile field
`panel_enemy_obstruction` accepts those values and `inherit` (default).
Inheritance follows the layout's validated common motion policy and falls
back to passage if the layout has no source assembly. It cannot change
ordinary door safety. Omission and the corresponding explicit default
share the same compatibility input. Preserve other fields, provenance,
placed identities and nondefault policy differences. Real startup and
native preflight resolve the same DATA paths. Existing package and loose
ordering, locking and restart rules apply. No new capability or script API.

**IMP-057 Increment 2, 2026-12-22.** The active v1 terrain profile can
carry a validated [window](../../content/geography/TERRAIN.md#provisional-terrain-window).
During preparation the adapter keeps the validated shipped field for
complete older replacements. It separates scheduling from the profile
before constructing the effective landscape digest. On a committed ticket
`point_query("world.terrain", {"op":"window"})` detaches the integral
limits and geographic bounds. WORLD reads this once per mapped host.
No extra domain, resource, record, script permission or live reload.

**IMP-057 Increment 1, 2026-12-22.** [Terrain inputs](terrain_inputs.gd)
join the production arrival composition under `world.terrain`. Require
`packs/stock#active`, typed surface, appearance and climate references,
in-bounds edits and explicit channel priorities for conflicting margins.
Final validation uses selected site and layout values. The committed index
returns the profile, possible appearances, eligible climate pools and local
effects for a covered pixel. Failed candidates publish nothing. See
[authoring](../../content/geography/TERRAIN.md) and the [WORLD consumer](../world/TERRAIN.md).

**PH ground policy, 2026-12-12.** DATA's ordered movement and surface
limits are immutable script constants. The shared surface validator
also serves NPC movement. All resolved fields, including patched values,
still pass through normal candidate validation and locking. No candidate
or validation result is retained by the schema. See [MOVE and RULE inputs](../move/GROUND.md#ground-motor-and-gait--imp-012-increment-1).

IMP-015 increment 4 adds [creation identity](../char/CREATION_IDENTITY.md)
definitions through this transaction. `preparation_gate()` is DATA's read-only
busy/locked projection; composition must check it before preparing adjacent
formula candidates. `prepare()` uses the same gate. A menu reservation or active
publication rejects without clearing candidates, rebuilding catalogs or changing
which owner reports the rejection. Reservations and ordered commitment are unchanged.

IMP-015 increment 2 adds `char.career` policy/source publication and cross-owner
preset/numeric checks through this same transaction. See the
[creation career contract](../char/CREATION_CAREER.md). Original assets stay
external; optional presentation failure and required choice validity are distinct.

IMP-010 increment 3 registers [variant declarations and scoped proposals](VARIANT_INPUTS.md)
in `world.variants` before preparation. Final candidate validation includes winning
variant/default references across layout, geography and media contributions;
selected alternatives undergo the accepted structural/resource checks on demand.
Installed definition precedence, omissions, publication reservations and durable
profile ordering remain this transaction's authority. Pure resolution never writes
session selections, unlocks content or adds fallible post-commit work.

IMP-010 increment 1 registers [geographic inputs](GEOGRAPHY_INPUTS.md) through
this same transaction. Required classic readers precede preparation; PCK-backed
identity metadata and baseline records feed the existing shipped hook. Complete
extent/coverage, typed references, scoped classic mappings and multiple-location
pixel indexes validate before publication. Layouts, variants, real WORLD/LOC/MOVE
physics, discovery and SAVE compatibility remain unavailable. No commitment,
omission, source-retirement or run-long locking rule changes.

IMP-009 increment 3 adds [faction/quest sources](FACTION_QUEST_INPUTS.md) with
origin-scoped logical pack resources, explicit legacy mappings, whole-text/list/
table replacement and fresh faction graph validation. Shipped sources use PCK
FileAccess; folder/ZIP/loose JSON contributions reuse this transaction. Rejected
records retain record/referring/provider/line diagnostics; reference failures
retain complete cycle/candidate context. Controlled semantic handoffs cannot
establish real FACT/QUEST usability. Commitment/omission/locking rules are unchanged.

IMP-009 increment 2 adds [item/spell inputs](ITEM_SPELL_INPUTS.md) within this
transaction. The trusted bundled hook reads fingerprinted DFU item JSON from
`res://` and the explicit selected classic spell/magic readers. Required base and
cast references validate after resolution; colliding spells retain separate IDs
and ambiguous legacy mappings. Checked conversion probes never establish real
ITEM/MAGIC readiness. No registry ordering, omission or commitment policy changed.

IMP-009 increment 1 adds [actor input schemas/readers](ACTOR_INPUTS.md) without
another registry. A trusted bundled contribution may return a checked `read`
failure instead of bytes; actor source diagnoses retain their source/record
context as `input_failure`. Reference issues can retain explicit `target` and
`provider`. Successful structural publication remains separate from unavailable
real CHAR/NPC/effect validation and cannot authorize gameplay use.

IMP-008 increment 2 adds the trusted [media source/preparation hooks](MEDIA_REPLACEMENTS.md)
within this same transaction. Every selected export's actual bytes validate before
reference validation/history; source-qualified resources prepare synchronously.
Media-only canonicalization and provider-qualified logical export paths preserve
the common whole-file/provenance/omission rules. Final DATA publication invokes no
adapter callback; CORE assigns prepared media after the durable step. With this
adapter enabled, checked `Overrides/media/` payloads are retained separately from
JSON contributions at first intake. Other loose intake remains unchanged.

IMP-008 increment 1 extends the separate classic reader registry with checked
loose image/texture/palette/VID formats and typed mesh/sound/HMI decoding, described
in [MEDIA_DECODERS.md](MEDIA_DECODERS.md). It adds no replacement contribution
schema, package export resolution or cache publication. Existing DATA/MOD menu
preparation, durable-profile ordering, omissions and run-long lock are unchanged.

IMP-007 increment 3 adds the real [font adapter](LOCALE_FONTS.md). Optional trusted
`validate_resource_path(path) -> String` rejects domain-specific logical paths
before mutation. Bundled contributions may supply explicit root/version metadata;
the prior catalog defaults are unchanged. Fonts compile after successful candidate
validation and before menu reservation; committed font assignment is synchronous
and adds no fallible work after the durable profile step. Existing order,
whole-file omission, provenance and main-menu locks remain authoritative.

IMP-007 increment 1 adds the production `text.catalogs` adapter and
[`text-csv-v1` intake](TEXT_CATALOGS.md). `.csv` contributions dispatch to that
registered reader; existing JSON schemas/operations are unchanged. The normal
shell registers bundled text explicitly before preparation. Adapter-owned bundled
contributions are shipped-tier bytes read from the PCK; filesystem declarations
continue to use the checked physical transport below. The earlier absence-of-
production-schema statements describe the IMP-005 delivery, not current text
readiness. Text availability does not establish later media/world/gameplay schemas.

`StartupProviderBoundary.definitions` owns `definition_registry.gd` for the
application. CORE owns the menu-entry transaction; MOD owns the selected plan and
profiles. This service does not decode classic records, implement a game domain,
execute package code, or establish SAVE compatibility. Classic readers remain
in their separate application-scoped registry. Normal consumers receive copies.

## Trusted adapter registration

Before classic preparation, call
`register_content_adapter(adapter, absolute_shipped_root, declared_files)` on the
startup provider. Registration enables that adapter for this startup. Each domain
has one owner. Required classic sources join `classic.register_adapter` and
`enable_capability` before any reader initializes; unsupported formats reject
registration instead of being relabeled as supported. The delivered classic
registry supports `bsa-v1` and IMP-007 increment 2's real `text-rsc-v1`.
See [structured text](STRUCTURED_TEXT.md). Later owners must supply real checked readers for
their formats. Late registrations reject without switching/reconstructing active
classic indexes. Adapter callbacks are trusted application GDScript, never loaded
from a package.

Adapter interface:

IMP-010 increment 2 also permits optional `validate_replace(previous, entries)`
before clearing a namespace's records. It receives detached inputs and must be
synchronous/pure like the other validators. Layouts use it to reject implicit
sibling-ID deletion; adapters without the hook retain their accepted semantics.
This adds no publication callback or fallible work after CORE's durable step.

| Method | Required result |
| --- | --- |
| `declaration()` | Stable `id`, `domain`, supported `operations` (`replace/add/patch`), optional `required_resources`, `capabilities`, `classic_sources` |
| `validate_record(id, value)` | Empty string on valid complete value, otherwise reason |
| `patch_record(previous, fields)` | `{ok:true,value:complete_record}` or `{ok:false,reason}`; explicit null/nested/list policy belongs here |
| `validate_references(resources)` | Array of failures with source/reason; may identify introducing contribution token and whether it may be explicitly omitted |

An adapter may memoize derived lookup keys during candidate validation, scoped
and cleared by `begin_candidate` / `finish_candidate`, and expose
`read_only_index(ticket)`. This changes no published/session facts or validation
outcomes. These are preparation-only callbacks, not runtime mutation requests. The registry's
`domain_index(domain)` calls that optional projection only with its **published**
ticket and returns a detached copy; before publication it returns `before_readiness`.

IMP-014 increment 3 additionally exposes `point_query(domain, context)` for
adapters with a prepared narrow point-query index. The registry supplies only its
actual committed ticket; before publication or without the optional provider it
fails explicitly. Holiday DATA uses this to avoid copying full geography/holiday
catalogs during regional date lookup. Candidate lifetime, validation, detached
results, provenance and locking remain the same; see [holiday contract](../rule/HOLIDAYS.md).
Geography uses this for validated membership/name/classic-mapping lookup keys,
then reads records through the authoritative registry's ordinary `query` API.
Failed candidates clear the projection; new tickets replace it. There is no
second record registry, publication callback or change to the durable commit path.

`json_envelopes` defaults to true for existing adapters. The production text
adapter explicitly declares false: even an empty JSON envelope cannot reset a
CSV catalog or bypass entry validation. Its versioned CSV reader owns operations.

Adapter declarations and validators/patch callbacks are synchronous and pure over
their supplied data copies; they must not yield or submit MOD/CORE state changes.
An asynchronous adapter needs its own checked ticket contract before integration.

Required resource names use the shared MOD relative-path validator. Combined
reference validation runs after all selected contributions. Legacy declarations
receive a detached full catalog; `reference_domains` scopes that detached input.
Optional `reference_projection` maps a subset of those domains to `full`, `values`,
`selected_values` or `kinds`. `full` is the default complete resource/record contract. `values`
provides resource domain/path and record IDs with complete detached `value`
objects; `kinds` provides only detached `value.kind` facts. Unknown modes or
undeclared domains reject adapter registration. These are trusted adapter read
contracts, not an authored-mod operation or permission to omit validation.

`selected_values` requires an external dependency domain and a trusted
`reference_targets(domain, detached)` selector. Only winning records in the
detached input may drive the requested path#ID list. Copy matching values
once. An optional `nested_reference_targets` step can follow one more link
in that domain, such as blocks placed in an NPC slot's layout. Omit absent
targets so the existing validator reports the missing reference and provider.
Scenarios select their layout. Variants select targets, alternates and
locations. Local audio retains full selector and profile field provenance
and requests only exact media export values from live scenery bindings.
The media owner still validates every export. Expand selectors with any
future validator dependencies and compare valid and broken inputs to the
full projection.

Opt-in [publication measurements](../../../design_docs/development/PERFORMANCE_ENGINEERING.md#inspect-data-publication)
report supplied counts per validator in the current preparation timings.
Each worker counts its own detached resources before validation. No record,
provider path, owner reference or additional history is retained. Reset
with preparation timings. Counts have no role in tickets, commit or SAVE.

The projection cases cover geography, layouts, variants, holidays, NPC archetypes,
M2 scenarios, NPC relevance, archery, timed magic, casting, health, spell
presentation, NPC spellcasting and local audio. Breath uses domain scoping alone and checks
the player in its detached policy. Only audited dependencies are narrowed. Own error-attribution
metadata and stored index facts remain available where consumed. No validator
receives mutable DATA-owned data. Derived indexes still obey begin/finish/ticket
rules. Published definitions retain every value and provenance field regardless
of the validator input shape. An unresolved required resource/reference blocks publication even
after omission. Unknown operations do not acquire universal merge/delete semantics.
No adapters are enabled implicitly: the ordinary build without production domain
adapters reports `adapters_unavailable`. Bounded fixture adapters are registered
only through the explicitly isolated verification launch path. Production source
adapters register explicitly in normal startup as documented above; their source
schemas do not establish later gameplay or world-assembly readiness.

## Sources and explicit contributions

Order is shipped defaults, each enabled package in the validated MOD order, then
the active CORE root's **`Overrides/`**. Default sources are explicitly declared
relative JSON files under adapter-owned, read-only absolute filesystem roots.
This is a filesystem intake transport, including exported installations; virtual
`res://` archive intake is not claimed by this transport. Future domain owners
must choose/verify their shipped transport with their assets.

Packages declare `content` as an array of relative JSON paths, or objects
`{"file":"relative.json","integration":"package.id:0"}`. An integration key must
belong to that package's declared relationship. Inactive optional integrations
leave their dependent files unread/unapplied. Ordinary unconditional contributions
remain active; suppression does not disable the entire mod. Required package
capabilities must have a registered implementation. Unknown capabilities, including
Luau/trusted-GDScript executable capabilities, block entry; omission cannot bypass
them. No executable activation, sandbox, lifecycle or window registration exists.

Within each source, files sort by normalized relative path; manifest enumeration
order is not precedence. Declared entries inside a file retain their order.
Duplicate normalized physical paths invalidate both copies and cannot be omitted
to select an arbitrary winner. Loose intake recursively enumerates only ordinary
directories; unsupported files, links, access failures and path collisions block
instead of becoming a successful empty override set. Missing Overrides means
explicitly no optional overrides. Required declared shipped files differ: missing
is a failure. No source is extracted, and package reads use MOD's checked boundary.

Normalization reuses `package_library.gd.relative_path`: `/` separators and
lowercase lookup, no absolute/escaping/dot/empty components, ADS/drive syntax,
Windows reserved device names, trailing dots/spaces or control/metacharacters.
JSON is UTF-8 without BOM, using the existing Godot JSON dialect (including its
last-value duplicate-property behavior). Files are bounded to 16 MiB by the
filesystem intake; normal package bytes retain the package access contract.

Loose file catalog/bytes and root failures are retained at first intake for the
application. Later pre-menu MOD rebuilds do **not** adopt loose edits, additions
or removals; restart is required. Loose-root repair likewise requires restart.
This is not an immutable/concurrent-filesystem snapshot guarantee. Package
repair/adoption remains explicit pre-menu Rescan/rebuild. Shipped declared inputs
are reread on rebuild so source failures remain truthful.

Envelope example (fixture domain only):

```json
{
  "domain": "fixture.records",
  "path": "items/main.json",
  "operation": "patch",
  "entries": [{"id": "sword", "value": {"power": 7}}]
}
```

Domain plus normalized logical `path` identifies the resource, independent of its
physical contribution file. Same basenames in different directories remain
distinct. A stable definition identity is `{domain, package, local, record}`:
`local` is `<normalized logical path>#<author record ID>`, and `record` retains
the exact author ID. This scopes local keys without renumbering records. Ordinary
package additions use that package ID; reserved non-manifest namespaces
`@shipped/<adapter ID>` and `@loose` avoid collisions with installed package IDs.
Matching replacements/patches preserve the original definition key and separately
record replacing/contributing provider identity.

## Shipped baselines

The stock and compatibility launch fixtures check the first candidate's
observed generator digest and explicit boolean hit flag for both packets
on the qualified source build. A cold miss is valid. An absent observation
or changed pin is a separate diagnostic. A failed guard never updates a
trust anchor. The fixtures also compare registered projection domains
against the [negative cases](../../tests/catalog_projection_faults.gd).
The full projection course exercises each fault and validates recovery.

At ordinary launch on four or more logical processors, DATA checks the
actual shipped adapter scripts before allowing helper threads. Geography
and layout independently prepare private first-add resources alongside the
faction/quest owner. Run all normal row checks. Join before ordered intake
and apply against existing state if an earlier file already targeted that
key. Attachments and every MOD and loose contribution retain their ordinary
reader, validation and order. Cache reads share only synchronized metrics.

Once intake is closed, geography and layout can validate references and
build their own indexes alongside ITEM's appearance reads. Each uses a
detached projection. Join before delivering issues in sorted domain order.
Neither group dispatches third-party code. Synchronous callers and other
compositions retain the sequential route. Failed thread creation falls back
to local work. Interrupts remain visible until the request is retired.
Neither group can publish, hold a ticket after the request, or outlive
the worker. See [measurements and limits](../../../design_docs/development/evidence/LAUNCH-PERFORMANCE-PASS-2-2026-12-12.md).

The geography, layout and faction/quest generators can transfer an owned
`shipped_baseline.gd` envelope into the same checked add operation. Normalize
order, JSON number types and decimal rounding on detached rows. Keep the
canonical encoder's contribution bytes for identity. This private path never
accepts a package, loose file or public caller's parsed object. Rerun the
baseline comparison when changing a generator, schema or normalization.

On the first ordinary candidate only, geography and layout can read two
versioned packets under the active storage root's cache directory. Readers
still check the classic sources, expected hashes and supporting manifests.
`shipped_cache.gd` requires the qualified engine and generator source hashes,
regular files, fixed lengths and SHA-256 pins before object-disabled decoding.
The packets hold normalized rows and the layout mapping profile. Rebuild
provenance using the qualified original contribution digest, revalidate rows,
resolve today's MOD plan and loose inputs and rebuild references and indexes.
No ticket, installed mod, session or SAVE state belongs in this cache.

Missing source scripts, a changed generator or an unrecognized packet disable
reuse. Fresh checked rows remain authoritative even when the optional verified
atomic write fails. Each fixed target has at most one staged replacement.
DATA serializes the rows before handing off detached bytes to one writer.
Only hashing, path checks and the storage adapter's verified publication run
there. Skip writing when a storage callback is installed. Join before the
next write and on every preparation return, including cancellation and
rejection, while the lease still belongs to this launch.
An explicit rebuild bypasses the disk cache. To qualify changed inputs, compare
the fresh and canonical paths first. Review the encoder digest, packet size
and digest against fresh results. The generator pin hashes the concatenated
lowercase SHA-256 hex strings of the listed UTF-8 scripts in order, normalized
to LF. Recheck separate-process hits and fallback before relying on new pins.
See the [December launch evidence](../../../design_docs/development/evidence/LAUNCH-PERFORMANCE-2026-12-12.md)
and [generator requalification](../../../design_docs/development/evidence/M3-CACHE-GENERATOR-2026-12-31.md).

## Operations, atomicity and provenance

For a whole-resource `replace`, the resource's `replacement_source` refers
to the latest replacement contributor. A later add or patch updates the
winner and leaves that source intact. Final reference checks can attribute
a missing required entry even when later edits contributed unrelated rows.
This diagnostic belongs to resolved resource provenance and never changes
the durable record projection.

`replace` resets the whole resource's record set where the adapter supports it;
matching record IDs retain prior origin. `add` requires unused target IDs and
`patch` requires existing IDs. Add/replace duplicate IDs are invalid; repeated
patch entries apply sequentially to the same record. Invalid late entries reject
**all** mutations from that file. All work is isolated on copied candidate state.
Internal JSON preparation uses a new outer map, resource header, record map
and contributor list. Prior rows are read-only. Replace touched records as
whole rows and keep patch callbacks detached. Public `apply_contribution`
first detaches its input, and candidate/active/query/index projections remain deep
copies. This removes redundant full-world copies for geographic catalogs without
sharing mutable input with callers or weakening whole-file rollback.
Text CSV intake now uses the same ownership pattern through the text adapter's
private `_apply_owned_csv`: a new outer map and one detached copy per touched
collection per file. Parser checks, atomic whole-file rejection, locale/record
identity, deterministic order and provenance are unchanged. Public `apply_csv`
and `apply_contribution` retain fully detached results; other CSV adapters keep
their existing public dispatch unless they supply the private ownership entry.
Other valid files may be visible in a failed diagnostic projection, but none of
that failed candidate can publish or satisfy normal definition reads.

Patch behavior is delegated to the domain adapter. The bounded fixture schema
implements omitted-field retention, supplied-field replacement, whole list and
nested-object replacement, null only for its explicitly nullable/ref fields,
and no deletion/deep merge. It is not a production game schema or an implicit
policy for every future content type. Adapters requiring finer nested/element
provenance must extend their explicit contracts before enabling those policies.

Each resource and record retains ordered contributors and latest applying winner;
each top-level field retains its winning source. Sources include provider,
physical root, normalized file, version and contribution token. Required combined
references are validated after all files. The fixture adapter reports the token
of the contribution that introduced an unresolved reference, so its entire file
can be explicitly omitted and rebuilt. Tokens are run-local content/source
fingerprints, not SAVE compatibility IDs.

Failures distinguish missing, unreadable, invalid paths, ambiguous paths, schema/
operation rejection, references, unsupported capabilities and unavailable adapters.
The UI reports source/reason and offers explicit omission only where permitted.
Shipped source, path-ambiguity and required-reference/source failures cannot be
waived by an arbitrary skip. `omit(token,ticket,mods)` requires the current failed
candidate and current MOD inputs/revision; it clears the candidate. The next
prepare rebuilds from clean defaults and validates the remainder. Any MOD revision
change clears omission choices; a changed file/version also has a new fingerprint.
No invalid file is silently skipped and no complete mod is silently disabled.

## Candidate, entry and lock boundaries

`prepare_content(mods)` calls DATA preparation only with the real valid MOD plan.
Every build starts clean, retires the prior ticket and returns `stage=candidate`,
`ready=false`, ticket, MOD revision/profile/input fingerprint, selected package
metadata, resolved resources/provenance and issues/omissions/inactive integrations.
`query(domain,path,id)` returns `before_readiness` until actual entry; afterward
it returns a copied record or a distinct missing result. Candidate success is
not definition publication. There is no character-specific definition registry.

`prepare`, `projection`, `active` and `commit` retain their full detached public
return by default. Passing `include_resources=false` explicitly requests detached
readiness/ticket/plan/package/issue metadata without record bodies. Ordinary CORE
startup uses that compact path for `prepared_content`, routes and `published`;
these controller caches are summaries. Record consumers use DATA `query`,
on-demand full `projection`/`active` or current `candidate_domains(ticket,domains)`.
The latter supplies detached font/text/preference resources for companion staging
and rejects a stale/invalid candidate ticket. `catalog_counts()` counts resources
and records from DATA without copying them. It grants no readiness or SAVE claim.

Content Diagnostics remains an explicit full inspection. It gets one detached
catalog and hands that owned projection to its report, avoiding extra copies;
mutating that report cannot change DATA. No lazy whole-catalog property getter,
shared mutable catalog, new persistent cache or action history is introduced.

CORE `continue_to_menu` first verifies the prepared candidate or rebuilds/validates.
For an already successful setup preparation, DATA's owner ticket, current MOD
revision/profile/planning input and exact source-byte identity must still match.
The provider observes shipped `res://content`, explicit adapter file declarations,
active classic inventory and enabled folder/ZIP package bytes after trusted view
factory callbacks. It then reuses only DATA's authoritative current candidate;
the caller's detached resources are not trusted as cached definitions. A changed,
missing, invalid, independently rebuilt or omitted candidate falls back to the
normal clean preparation. An unreadable/unsupported identity observation disables
reuse and lets the existing owners validate; it cannot bless stale content.
The conservative package fingerprint includes complete enabled pack payloads,
not just file size/mtime, so very large packs can add hashing work at Continue.
Discovery changes still use normal MOD Rescan semantics. Captured loose
DATA/media remains first-intake/restart-only, including explicit rebuilds.

Formula, inventory/HUD factory, font/locale, selected MIDI-bank and mod preference
staging still runs on every Continue. A companion preparation failure clears the
provider's reuse identity and prevents publication. Menu/profile/publication
failures may retain a still-current candidate for the outstanding retry; all
reservations/checks run again. The original DATA/RULE reservations, checked menu,
profile persistence and final lock sequence remain intact. Direct automatic
menu startup does not calculate a reuse fingerprint that cannot be used.
Dirty profiles require explicit
`save` or `run`; neither path persists invalid content. The normal UI labels them
Save and Continue / Continue for This Run. A valid startup with no edits retains
the approved optional-setup preference; required failures always remain in setup.

The checked entry sequence is synchronous and does not yield:

1. Verify a current validated DATA candidate and matching source bytes, or rebuild
   DATA from current validated MOD inputs; refresh all companion staging checks.
2. Reserve normal MOD mutation requests and the exact DATA candidate ticket.
   Publication-failure checks occur here. Reentrant edits/preparation/Continue
   reject as busy; no obsolete callback can replace the reserved candidate.
3. Ask the menu provider for its checked creation/readiness result. Failure
   releases reservations and enters menu recovery, with no DATA publication,
   profile/history advancement or run lock.
4. Stage/verify/replace one profile store using the existing process-leased,
   flushed atomic replacement. Save and Continue includes pending edits;
   Continue for This Run preserves saved entries. Both include successful-profile
   history **only in this checked menu-entry transaction**, never on ordinary
   profile Save/selection. Failure retains committed storage, pending edits and
   uncommitted DATA and releases reservations.
5. With no fallible I/O/callback remaining, publish the reserved DATA state,
   lock MOD to its exact plan/selected package metadata, record CORE menu entry
   and present the actual title. This is the logical menu commit, not a claim of
   physical power-loss atomicity between RAM, a display frame and disk.

The final assignment steps cannot independently reject normal requests after
the durable profile step. Controlled publication failure is injected before
reservation, not after a half commit. A repeat Continue at the menu is idempotent.
Failed entry does not expose invalid definitions or a falsely locked plan.

The provider owns one `{ticket,digest}` identity only while the current successful
unpublished preparation may be continued/retried. Replacement, failed composite
preparation, successful commit or application disposal releases it. The temporary
path/hash map is released after each observation. DATA remains the sole candidate
owner; explicit **Rebuild Definitions** always prepares cleanly. Nothing from
this reuse mechanism enters SAVE, a completed-action log or a disk cache.

Pre-menu MOD-only rebuilds reuse published classic readers without repeating
source preparation or constructing temporary indexes. Explicit source selection
still validates through IMP-004; the provider's diagnostic preparation counter
lets the fixture verify that unrelated rebuilds do not call it.

Returning to title, changing characters, controlled CORE load entry or opening
post-entry Setup cannot unlock/rebuild/replace the published configuration. MOD
projections use retained active metadata after locking. Runtime source changes
remain restart-only under IMP-004. Session cleanup never disposes DATA/classic
readers; application shutdown disposes them before releasing storage. Restart
creates new editable owners and revalidates persisted profiles/current loose input.

`publish_packages(classic)` remains a rejecting legacy direct-publication call;
normal production startup uses `prepare_content` and the checked commit above.
Preserved controlled startup/classic fixtures explicitly opt out of the real
pipeline for their named interface tests and do not qualify real publication.

SAVE receives the eventual read-only active plan/package/definition-provenance
context through its later compatibility integration. No `save_compatible` success
is fabricated, and CORE's real SAVE/CHAR/WORLD providers remain unavailable.
Later layout/variant and IMP-061 assembly schemas, real domain/physics/SAVE
integrations and IMP-050/051 executable activation are still required from their
owners. Delivered source schemas do not close those M1 requirements.

## Formula publication participant — IMP-006 increment 3

The same startup provider now owns RULE's formula registry. Formula preflight uses
the real MOD plan before DATA validation; actual menu entry reserves both exact
candidate tickets. Menu/profile failure releases both reservations. After the
existing durable profile/history step, DATA and formulas publish by assignment
and MOD locks to that plan before CORE exposes the actual menu. Empty registries
lock too. No callback/I/O is added after the durable step. Returning to title/setup,
loading or changing preferences cannot replace the registry.

Formula failures have a separate explicit provider-level omission unit and clean
rebuild. This does not omit a DATA file or disable a package. MOD dependencies,
remaining registrations and DATA candidates revalidate on Continue/rebuild.
Invalid plans discard obsolete formula candidates. The initial hook has no DATA
formula-reference schema; real dependent owner schemas remain later integration.
See [RULE's concrete formula contract](../rule/FORMULA_DISPATCH.md).

## IMP-007 increment 4 composition

The separately enabled application preference adapter/store/editor now joins the
same checked menu transaction; see [MOD/PREFERENCES.md](../mod/PREFERENCES.md).
The [translation authoring operation](TRANSLATION_AUTHORING.md) publishes only
separate authoring generations and never calls this registry's prepare/commit APIs
or bypasses the active MOD/DATA lock. Runtime author CSV uses an explicit new codec
column under the accepted real-CSV transport; existing brace syntax is unchanged.

## M1 audit remediation — 2026-11-22

Adapter declarations may specify `reference_domains: Array[String]`. DATA passes
`validate_references` a detached resource dictionary containing those domains;
absent domains remain absent. A declaration without this field retains the full
catalog input. Invalid declarations reject registration. This scopes copies, not
validation policy: each stock adapter declares all domains its validator reads.
In particular layout includes geography/media, variants include layout/geography, and
mod preferences include text catalogs. Validators remain synchronous and pure;
no shared mutable owner catalog crosses this boundary.

DATA transfers its private candidate into its private active slot at commitment,
then returns the same detached public projection as before. CORE owns that return
value without another duplicate. Public `active`, `projection`, `query` and
`domain_index` results remain detached. No fallible step or adapter callback is
introduced after durable profile commitment.

Automatic startup with no setup/profile choice consumes the candidate just
prepared in the same synchronous `check_content` stack. It reserves the exact DATA
and formula tickets through the existing menu transaction. Interactive Continue
still rebuilds from clean defaults and checks current package files, including
edits made while setup was open. A prepared projection is never itself authority
for admission. This qualifies the older statement that every Continue rebuilds:
automatic startup has no intervening user callback or frame requiring a second
identical preparation. Recovery, reservations, omissions and run locking retain
their existing contracts. Diagnostic microsecond measurements are recorded in
`definitions.timings`; they impose no new gameplay latency budget.
# IMP-014 calendar policy

The application registers `time.calendar:policy/world` (`calendar-clock-v1`)
before preparation. Its complete validated opening, weekday/anchor, seasons and
rate use this existing transaction and lock; fixed calendar units/epoch cannot
be overridden. See [TIME](../time/README.md) for schema bounds, precision,
compatibility, provenance and recovery. No publication/omission policy changes.

## Effect policy inputs

The [IMP-058 authoring contract](../../content/magic/README.md#imp-058--interception-and-continuation)
uses the existing counter and timed profile domains. Both replace an
entire nested value on patch. Validate order, gates, limits, profiles and
reference kinds before locking. For incoming-effect and continuation
references use the contributor for the top-level value field, including
its recovery token. A later patch to provenance leaves attribution
unchanged. The installed negative and repaired candidate are recorded
in [the review](../../../design_docs/development/evidence/IMP-058-DELIVERY-2026-12-28.md).
