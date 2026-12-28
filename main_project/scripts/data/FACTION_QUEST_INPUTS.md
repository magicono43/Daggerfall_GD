# Faction and quest source inputs — v1

**2026-12-24 · IMP-028 Increment 1.** The original structural contract below
remains the transport and controlled probe. The production adapter now also
runs [QUEST static validation](../quest/DEFINITIONS.md) against final
winners before CORE may commit. The earlier unavailability statements about
QUEST grammar apply to the structural API and the historical delivery only.
FACT, generation, execution and SAVE compatibility remain separate gates.

The declaration also requests the item/spell kind projection and only
`profiles#policy` from ITEM construction. Structural lookups still return
`semantic_ready=false`. The independent QUEST point reads require a
committed registry/ticket pair. Neither `domain_index` nor a successful
`validate_handoff` exposes staged quest definitions.

The one extension to record patching is the
[list_edit_v1 directive](../mod/README.md#author-a-quest-pack). Use it
alone in a list patch. It resolves scoped entries against the preceding
winner and serializes canonical v1 rows, preserving order and omitted
values. List text after a keyed edit represents the new list, with fresh
row positions. Unedited v1 sources and all script bytes remain unchanged.
Cell strings must round-trip through the existing unquoted v1 grammar.
Removal retires the entry's leaf provenance. A subsequent complete data
patch retires all earlier entry overrides. Winning keys use
`entry/<URI-encoded row key>/<field>` with `data` as the inherited source.
Every operation still uses the same package order, permission, envelope
rollback, exact projection and final typed-reference gates. Diagnostics
separate the referring field from a target removed by whole replacement.
Recovery may resolve a literal label against the exact failed ticket.
That lookup cannot publish content or activate a view or font.

IMP-009 increment 3, DATA-009/012; Godot 4.7.2 / Windows. Approved GAD-01/10,
DATA-001/002/003 and PROJECT-DATA-D01 apply. The source profile and licenses are
in [PROVENANCE.md](../../content/faction_quest/PROVENANCE.md). Source publication
does not establish gameplay usability, opening-content readiness or compatibility
with saved state.

## Production registration and lifetime

Normal startup calls `enable_faction_quest_inputs()` before preparation, alongside
accepted actor/item/spell inputs. This adapter requires no new classic source;
its baseline combines shipped DFU text and original project work. Existing selected classic dependencies
are unchanged. `bundled_contributions()` reads the explicit fingerprinted profile
through PCK-capable `FileAccess`, validates every source and emits one atomic
shipped contribution. Failed sources do not emit successful empty catalogs.

The existing `definition_registry.gd` resolves shipped → checked MOD folder/ZIP
in dependency order → captured `Overrides/`. Only versioned JSON envelopes enter
package/loose transport. Quest text is supplied as a complete JSON string, never
loaded/executed as package code. Reuse checked MOD file access and explicit
rescan/revalidation; loose edits retain existing restart rules. Every candidate
reconstructs source mappings, table indexes and hierarchy from scratch. CORE owns
reservation, interrupted/stale commit rejection, durable profile ordering and
actual menu publication. Menu entry locks the configuration for the run.

`faction_quest_source_reader.gd` additionally accepts an explicitly selected path
for checked raw source access, including `res://`. It opens READ, bounds the file,
closes handles, caches a private complete result, verifies the current hash on
each read, and returns detached copies. Changed/retired sources require restart.
No directory discovery or source switching occurs.

## Identity and operations

Domain `faction-quest.inputs`, schema/capability `faction-quest-inputs-v1` /
`data.faction-quest-inputs-v1`. Required baseline resource `packs/dfu` has 652
records including 366 factions, 269 quests, six lists, ten shared tables
and [one border definition](#political-inputs). Each registry key
retains domain, originating package and `packs/<origin>#local-record`.

Shipped origin is `@shipped/faction-quest-inputs-v1`. Its explicit profile assigns
`faction-<classic ID>`, fixed `quest-000..264`, and explicit list/table IDs.
Legacy mappings are `faction:<number>`, `quest:<classic source name>`,
`list:<declared list name>` and `table:<declared table name>`. Mappings are exact,
case-sensitive and explicit; names/localization and basename discovery cannot
allocate or remap IDs. Unrelated packages may both add `same-basename` under
`packs/package.a` and `packs/package.b`. They remain independent definitions.
New records must use their origin's resource (`packs/loose` for loose additions),
with arbitrary stable local keys and no coordinated numeric range. Display names
may repeat. Optional mappings cannot be ambiguous in the resolved catalog.

Envelopes support `add`, whole-resource `replace`, and record `patch`. Existing
explicit targets retain original identity and accumulate contributors/field
winners. Ordinary patches replace supplied top-level fields. Complete `data`,
arrays and source text replace as units. Only `list_edit_v1` edits individual
memberships. There is no generic deep merge, executable line merge, implicit
weighting, record deletion or null reset. Omitted fields retain prior values.
Baseline kind, input receipt and classic mappings
are immutable; additions cannot claim shipped receipts. Replacement data may
change authored values but retains original evidence separately. Invalid late
entries reject the complete contribution. Omitting one contribution revalidates
all remaining mandatory references; it cannot waive them.

Use [guild_v1](../mod/README.md#guild-jobs) to opt individual list rows into
the guild index. The flag, target and row still belong to the structural
list. The metadata object is keyed by exact entry ID. A keyed edit can
replace one rule or remove it with null. Removing an entry also removes
its rule. Patch complete `data` and `guild_v1` together to replace
the list and rules. Patching only `data` preserves the previous rules.
The guild's optional `fact_v1.guild.offers` object selects the standing
and consequence factions and substitution policy. Resolve these at
publication against the winning FACT nodes.

## Versioned source schemas

All sources are complete UTF-8, at most 16 MiB, without NUL or invalid scalars.
An optional BOM and original line endings survive in complete text. Parsing uses
a separate normalized line view. Positions are one-based physical lines; zero
denotes authored additions without a physical line. Encoded source integers are
signed i32; table tokens also accept nonnegative `0x` hexadecimal up to u32.
Those are raw source values, not owner-enforced gameplay bounds.

| Kind | Checked structure / units / optional fields |
| --- | --- |
| Faction source | Positive unique classic IDs after `#`; tab depth supplies parent; no skipped depths. Explicit root is `{}` after adaptation. Semicolon comments ignored for structure. Case-insensitive tags; repeated `flags` OR, other scalar duplicates fail. Original raw tags/values/lines survive in immutable `input.original.authored_fields`. |
| Faction definition | Exact `metadata`, `defaults`, `parent`, `allies`, `enemies`, `flats`, `line`, `field_lines`. Name/type required. `rep` and optional `rank` are authored defaults, never live values. Optional omitted fields stay absent. |
| Quest source | Complete uninterpreted `text` and physical `line_count`. No grammar, command activation, QRC/QBN transport conversion or unsupported-line stripping. Arbitrary nonempty readable text is structurally stored; it remains semantically unavailable. |
| Selection list | Exact `*name,group,membership,minReq,flag,notes`; strings except i32 `minReq`. Flag is `0`, `1`, or `X`; one-character membership and nonempty group retained for QUEST interpretation. Each row has primary key, typed values, source line and explicit path/ID quest target. |
| Shared table | Explicit `id,*name`, `*name,p1,p2`, or `*name,p1,p2,p3`. `id`/`p1..p3` are numeric raw parameters; `name` is the case-sensitive primary symbol, not a faction/quest definition ID. Preserve all rows and exact complete text, columns, primary key, derived index and line locations. |

Faction numeric metadata: `type`, `summon`, `region`, `power`, `flags`, `ruler`,
`face`, `race`, `sgroup`, `ggroup`, `minf`, `maxf`, `vam`; name is presentation.
None is silently normalized into gameplay state. `region` retains source one-based
units and `-1` sentinel (DFU decrements nonnegative regions during interpretation).
`ruler` remains a raw source parameter, not an invented faction-ID reference.
Summon/face/race `-1`, unknown group/type codes, power and min/max parameters remain
raw interpretation inputs. FACT/LOC/WORLD/appearance owners must define supported
classification, reference requiredness, region mapping and appearance selection.
An absent field is distinct from explicit zero or `-1`.

Raw allies/enemies retain source integer slots including zero in original receipts.
Adapted positive targets are explicit faction path/ID references. Zero becomes
an unused slot `{}`. See [political inputs](#political-inputs) for direction,
overlap and capacity. Parent
cycles always fail with complete paths. Each validated parent yields fresh sorted
children; reparenting removes old edges. Appearance preserves `[-1]` or
`[archive,record]` (archive 0..16,777,215; record 0..127), not random face selection
or a claim that an actor/texture owner has validated the reference.

Table comments/sections begin `-`; inline `--` is a comment. One schema is required.
Exact cell counts reject truncation/trailing values; unsupported schemas fail.
Primary symbols cannot repeat; numeric non-primary aliases may (e.g. static message
1006 with two case-distinct names). A schema-only table/list is an explicit valid
empty source; empty bytes are `empty`. Complete text and typed projection must agree
on every contribution. Duplicate same-list quest targets fail even via aliases;
membership in different lists is allowed. No combined-pool eligibility/weight/RNG
policy is selected. Shared p1/p2/p3/id references remain source parameters until
the real table consumers validate them; in particular spell index 58 never picks
one accepted spell collision arbitrarily.

## FACT gameplay publication

IMP-032 adds one optional top-level `fact_v1` object to faction records only.
The eight-field `data` object and structural APIs are unchanged. A patch
replaces the entire policy. Omitted fields have the defaults below.
[Examples](../mod/README.md#attach-a-faction-to-a-clerk) use the same
envelope as other DATA contributions.

| Field | Meaning |
| --- | --- |
| normalize | Boolean, default true. False exempts this entry from calendar drift. |
| region | Exact geography region key, or empty for no region. Otherwise use the one-based source value. Missing and −1 have no region. 63–71 on vampire records are source territories outside MAPS. |
| guild | Empty or complete object with stable group and variant, at least two distinct permanent skill IDs, and nonempty ordered rows of [minimum standing, high skill, second skill]. Component thresholds cannot decrease. Skills are 0–100 and high ≥ second. |
| provider | Exact faction key with guild policy, by default self for a guild and empty otherwise. Empty explicitly disables provision. No name, parent, shop class or first-child selection. |

The gameplay index checks the final directed graph, defaults −100…100,
social group −1…10 and positive canonical integer aliases. Stock regional
requirements come from the source tuples (type, social, guild) (15,0,4)
and (14,3,15), independently of winning display names. Each required key
has exactly one candidate. Additional roles must also be unambiguous.
Map-eligible settlement regions need both roles. Authored regional slots
need a matching role for the location. Missing
affiliation closes the affected interaction or room. The raw placement and
the separate building and service authorizations remain unchanged.

Use `fact/catalog.gd::read(defs,ticket,kind,key)` for detached alias,
existence (`exists`), narrow reaction targets (`reaction`),
identity (including sorted children and the immediate-parent-first walk),
filter (region/type/social/group), affiliation or guild results. Only the
standing owner needs the initial defaults projection. The registered adapter
holds derived indexes only for its DATA lifetime. Rejected candidates drop
them. A structural index never supplies runtime authorization.
[Owner contract](../fact/STANDING.md) covers session and native state.

## Political inputs

The existing `packs/dfu#province-borders` record also accepts a
`simulation_v1` object. Its fields override
[stock values](../fact/political_policy.gd) as one top-level winner.
Unknown keys fail. Omitted fields keep the following values.

| Fields in order | Defaults | Validation |
| --- | --- | --- |
| week, period, minutes | 7, 38, 43140 | Integer 1–1000000. First two in days, last in game minutes |
| power_divisor, power_step, bonus_divisor, ally_divisor, loss_divisor, margin | 10, 1, 3, 5, 10, 2 | Integer 1–100 |
| bonus_low, bonus_high | 20, 70 | Ordered inclusive bounds within 20–70 |
| replacement, common, alliance, rivalry, declare, battle | 30, 3, 0, 30, 100, 95 | Integer 0–100 |
| peace | native | native or dfu |
| after | standing, power, diplomacy | Exactly this ordered array, including every dependency |

See [settlement](../fact/STANDING.md#political-settlement) and
[author examples](../mod/README.md#political-updates).

Only the final `data` field supplies parent, allies and enemies. Replace it
in full, including any holes. The adapter pads omitted trailing positions.
No lookup back into original edges occurs. Ordinary children remain sorted
by stable ID. For compatibility use the original physical faction header
line as the sort key for shipped identities, including overrides and
reparenting. Append additions by stable key regardless of their supplied
line. Build both lists from final parents. Resolve special IDs by the
validated aliases and reject cycles in generic invocations.

Optional top-level `politics_v1` on faction records replaces as one object.
Its supported fields follow.

* `participant` requires boolean `active`. Omission follows shipped
  classification only. DFU types 2, 3 and 7 qualify except aliases
  17, 514, 844–848, 240, 810, 813, 811, 852 and 350. Resolve all through
  the final alias table. Additions require opt-in. Optional signed 32-bit
  `order` defaults to zero, ties sort by full key. Optional `immune`
  replaces bit 16. `news` enables regional publication (default for type
  7). Set `fact_v1.region` to a validated region key. Only provinces
  with a region can fight. Bit 1 marks common news. An explicit
  `individual` must name a direct type-4 child, or be empty for generation.
  By default use the first child in source order only if an individual.
  `bonus` sets the initial 20–70 value, otherwise draw it.
  `bank` selects Nord, Khajiit, Redguard, Breton, Imperial, WoodElf,
  HighElf or DarkElf (race 0–7 respectively). Absent race, −1, 11 and
  17–19 use Breton. A missing title uses 0. Titles 0–12 choose Lord,
  King, Queen, Duke, Duchess, Marquis, Marquise, Count, Countess,
  Baron, Baroness, Lord, Lady. Even titles use female parts, odd male.
  Absent active power starts at one. Explicit active power must be
  1–100. Inactive records supply only fixed input power (absent zero).
* `legacy` defaults true on shipped factions and false on additions.
  Compatibility preserves three ordered slots per side including repeats,
  overlaps and holes. Native forbids duplicates and same-direction conflicts.
  Both forbid self-links. Opposite directions and ordinary cycles are legal.
* `capacity` defaults to three. Native accepts 0 through 2147483647 per
  side without reserving unused space. All declared positions must fit.
  Compatibility requires three and DFU effects read only the first three.
* `policies` maps a local policy ID to a nonempty list of routes. Reserve
  `direct` and `dfu`. A route requires `path` (a finite array of `parent`,
  `children`, `allies`, `enemies`), signed 32-bit `weight`, positive signed
  32-bit `divisor`, `round` (`zero`, `floor`, `nearest` with ties away
  from zero), and a boolean `repeat`. The length is the exact depth.
  Empty path means self. Missing optional paths yield no contribution.
  Round amount × weight / divisor for each endpoint. Count all walks if
  repeat is true, otherwise count a destination once within that route.
  Separate routes contribute independently. Reject unsafe products, path
  counts and per-target sums of absolute contributions above 2⁶³−1.
  Neither registration order nor intermediate caps influence the sum.

In `actor.inputs:catalog`, a faction effect still needs a checked
`classic_command` and matching typed fields. Optional sibling `policy`
selects direct, DFU (`dfu`) or one named policy on the exact alias target.
Unmodified imported biography data defaults to DFU. Replacing that data
defaults each unmarked effect to direct. Unrelated patches preserve the
data contributor. Unknown policies and targets fail candidate validation.

Patch `packs/dfu#province-borders` in this domain with the entire
`data.pairs` array. Each pair contains two distinct stable geography
region keys and authorizes both directions. Duplicate or reversed pairs
and missing regions fail publication. The ticket-bound
[WORLD query](../world/province_borders.gd) answers province geography
and declared endpoints. It rejects unknown inputs. See
[mapping evidence](../../content/faction_quest/PROVENANCE.md#province-borders)
and [clerk example](../mod/README.md#attach-a-faction-to-a-clerk).

## Membership rules

Preserve the four existing guild fields. Optional `rules` must declare
`"base":"membership-v1"`. Unspecified fields inherit the defaults below,
including when the entire rules object is absent. A patch replaces the
whole `fact_v1` field. Supply the complete intended policy.

| Field | Default and validation |
| --- | --- |
| ranks | One pair per row. Stable ID and nonempty title. Default IDs are rank-0, rank-1 and so on, with numeric titles. IDs must be unique. |
| admit, entry | [0,22,4] and index 0. Admission is independent of advancement. Standing ranges from −100 to 100. High and second use distinct permanent skills, both 0–100. |
| review, select, retain | 28 positive whole world days. contiguous stops at first failure, highest permits a later passing row. −1 expels, a valid row index floors rank. |
| requires | Empty. Map admit or an individual rank ID to [exact guild key, minimum stable rank ID]. Dependencies must resolve without cycles. |
| capacity | One per group per set. Use the same positive integer across a group. |
| resign, cooldown | true and zero. A positive integer holds reapplication until departure day plus this many days. |
| recruit | Empty for ordinary admission. Otherwise declare all fields below. |

Recruitment weights map one or more of `exterior-lock`, `pickpocket`,
`theft`, `civilian-murder`, `watch-kill` to positive integers. `threshold`
and `minutes` are positive integers. `context` accepts outside, town or
anywhere. `quest` is the exact scheduled, giverless initiation definition.
`retry` is −1 for permanent closure on failure or refusal, otherwise the
nonnegative delay in game minutes before fresh deeds count. Use repeatable
quests with retries. Authored success always closes the opportunity.
Entry rank for this route is always zero. Whole-number policy limits are
signed 32-bit except bounded rows and rank indices.

DATA prepares guild, provider, rank and deed indexes on the final candidate.
A policy conflict, broken exact reference, circular requirement or
incompatible initiation prevents publication. The two pinned, hash-checked
stock bindings are inspection-only exceptions. See
[the author example](../mod/README.md#configure-a-hall-and-initiations).
Classic membership policy is applied before overrides by
`faction_guild_policy.gd`. Fighters 41, Mages 40, Thieves 42 and Brotherhood
108 use their own faction. Halls 82 and 92 map to 21 and 26. Other temples
and the ten knightly orders follow the adapter tables. Faction 510 has no
stock guild authority.

## Guild benefits

`rules.benefits` is optional. Missing fields inherit only the selected
baseline. `base` accepts `none` (default), `fighters`, `mages`, `thieves`,
`dark-brotherhood`, `order` or one of the eight lowercase deity IDs in
[the policy tables](../fact/benefit_policy.gd). The stock adapter declares
these before overlays. A legacy policy retains the representative and
application route. Unknown services confer no entitlement.

| Field | Meaning and bounds |
| --- | --- |
| routes | Role ID to [service ID, nonempty caption, uppercase shortcut, minimum rank, discovery rank]. Use −1 for public, otherwise a valid zero-based index. E, J and T belong to the menu. R moves resignation to S. Multiple roles for the same service must agree on its default gate. |
| gates, overrides | Map stock or registered service ID to minimum rank. Variant overrides win over guild gates, then the route or selected baseline. Discovery is checked separately. Order claims always require membership. |
| trainer, maximum | Unique stable CHAR skills. Defaults to the baseline trainer list, separate from joining skills. Maximum permanent value 0–100 inclusive, default 50. |
| member, public | Gold per actual player level, 0–1,000,000. Defaults 100 and 400. Refuse final amounts outside signed 32-bit nonnegative range. |
| entry, rest, refill | Minimum rank. Absent benefits stay disabled. Stock entry starts at 6 for Fighters and Mages, 0 for Thieves and Brotherhood. Fighters rest and Mages refill start at 0. |
| repair, gold, adjust_authored | Integer percent per rank, 0–10, default 10 for Fighters, otherwise 0. Floor the factor in 256ths and floor each application. Fixed or ranged gold needs explicit true. Generated gold has minimum one. |
| partners, limit | Unique exact guild references in order after the issuer. Declare a limit from one through source count including issuer. Only applicable sources count. Combined prerequisite and partner graph must be acyclic. |
| pieces, materials | Order only. Nonempty distinct pool within dfu-item-102 through dfu-item-108 and one valid plate material per rank in rank order. The stock ten-rank table starts with Iron. Final ITEM profiles must support the selected materials. |
| rooms, ship | Order only. Default away rooms at 4, ship fare at 6. Home uses the faction's resolved region at every member rank. No automatic property or travel booking. |

See [author examples](../mod/README.md#configure-guild-services-and-recovery)
and [owner responsibilities](../fact/STANDING.md#services-and-earned-claims).
`fact_v1.initialize` may explicitly declare `standing-default-v1` for a new
definition. `fact_v1.optional_v1` is the independent compatibility rule
for a membership whose required faction remains present. The final DATA
policy must agree with the original saved opt-in, group, variant and stable
rank. See [native checks](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).

## Access, validation and unavailable owners

`lookup(registry,path,id)` returns detached structural records only after actual
publication. Any other use returns `semantic_unavailable`. `lookup_mapping()`
requires exactly one explicit match; `children()` derives a detached faction
projection; `table_row()` addresses the declared primary key exclusively.
Missing, unavailable/unreadable, empty, malformed, ambiguous, unsupported,
before-readiness and changed-source outcomes remain distinct. Parser failures
carry source/line/record/referring/target; registry failures retain provider and
reference/cycle context. No successful empty quest substitutes for failure.

`validate_handoff(record, trusted_controlled_callable, resources)` is a pure
`faction-quest-validation-v1` interface probe. Inputs are detached and identify
all required faction field checks or QUEST grammar/command/reference checks.
Responses require `ok`, `static_valid`, exact sorted `checked` acknowledgements,
empty `unsupported`, explicit `runtime_checks` and typed static `references`.
Static references must resolve in the supplied candidate resources. Every quest
physical line requires exact line/text disposition; executable lines additionally
require a supported command identity. Unknown commands, incomplete coverage,
missing static targets and malformed responses reject the entire handoff. Deferred
runtime checks remain separate. Controlled providers always return
`interface_only:true, semantic_ready:false`; they cannot certify production,
register custom commands or execute package callbacks. Production QUEST
validation runs separately. FACT interpretation remains with IMP-032.

Source operations never draw live RNG, create actors/quest instances, allocate
persistent IDs, mutate reputation/membership/politics, start quests,
mark acceptance/completion, grant rewards or reset a save. Startup-list membership
is distinct from CORE-012 mandatory opening content and optional tutorial policy.
SAVE/FACT/QUEST must validate changed-content compatibility and explicit migrations;
same ID/name never authorizes state reset, quest restart or repeated rewards.

IMP-036 adds an optional startup_v1 array on quest records and a
ticket-scoped startup read. See [authoring](../mod/README.md#author-a-quest-pack).
At shipped ingestion the verified profile digest selects the matching
[native adaptation](../../content/faction_quest/PROVENANCE.md#opening-adaptations-2026-12-27).
Retain original input provenance and validate the adapted data. Package
and loose data patches then win normally. A patch to another field never
becomes the source of a registration. Validate the final graph before
publication and keep it separate from the old DFU offer lists. Cache
validated building candidates for these definitions at the same ticket,
excluding issuer-dependent expansion. Reservations remain per instance.
See the [M2 acceptance record](../../../design_docs/development/evidence/M2-ACCEPTANCE-2026-12-22.md)
for the delivered source-reader scope.

## M1 audit query maintenance — 2026-11-22

`validate_references` retains only its validated sorted child keys, explicit
mapping keys and diagnostics in a ticket-scoped derived index. Candidate begin
clears it; failed final validation clears it. `children` and `lookup_mapping` use
`registry.domain_index(DOMAIN)`, which requires the exact actually published
ticket, then read authoritative records through `lookup`/`query`. They no longer
request or copy geography/layout/text/media records for a faction-only query.
Returned index/child arrays are detached. This introduces no FACT/QUEST state,
new resolution policy, semantic readiness or extra publication callback.

## Regional policy

Add regional_v1 to the same shared borders record. This is a whole-field
winner. Omission keeps [the stock joins and values](../fact/regional_policy.gd).
Resolve aliases and type/area checks on final winners before publication.
A custom area supplies province, temple and coven keys. An empty coven
explicitly opts out. Extra provincial actors can share an area, but its
single province field names the power source. A participating type 7
requires a mapping even with news disabled. Changing a shared role
requires three distinct active keys (merchant, thieves, brotherhood).
Coverage and [source exceptions](../../content/faction_quest/PROVENANCE.md#regional-conditions)
are explicit. Overrides can activate an excluded region with a valid
geography record and subjects.

| Field | Meaning |
| --- | --- |
| after | Fixed ordered array of diplomacy, conditions, market |
| roles | Stable key per overridden global role |
| feedback | threshold 1–1000000, signed high, low, famine, war, thieves, brotherhood steps within ±100 |
| areas | Stable area to partial override of province, temple, coven or any condition object below |
| closures | List of exact region, service capability, kind and non-inactive phase. Supported capabilities are train, inn, sell, sell-repair and bank |
| prices | Validated [ECON parameters](../mod/README.md#configure-quotes) for all mapped territories. Included in the government signature. |
| price_news | Distinct participating region keys for local band changes after a completed daily publication. Default empty |

All five objects take boolean enabled, public and phases, integer variant
0–255 and audience (distinct participating region keys, empty means
local). Defaults are enabled and public, start/end only, variant zero,
local audience. A phase change never repeats a start.

- famine and plague take start 0–100, guard boolean and recovery.
  Defaults 2, true and computed. Plague also takes signed temple and
  province steps, default −1.
- persecution, crime and burnings take chance. Persecution takes
  temple step and limit (0 disables the ratio test, otherwise 1–100,
  default 2). Crime takes province step. Burnings take coven step.
  All steps default to −1, within ±100. A computed chance or recovery
  is −1. Otherwise give 0–100 inclusive.
- Use [author examples](../mod/README.md#regional-conditions) and
  [settlement](../fact/STANDING.md#regional-conditions) for the formulas.
  This does not grant scripting or arbitrary formula registration.
