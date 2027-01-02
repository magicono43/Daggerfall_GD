# MOD package, profile and dependency contracts — IMP-005

IMP-057 adds [terrain, surface, water and nature examples](../../content/geography/TERRAIN.md)
under `data.terrain-v1`. Packages and captured loose files contribute
data through the menu lock. No package code executes. WORLD rechecks the
effective dry floor, landing and doorway clearances on exterior entry and load.

PH-21 adds [named dungeon crossings and a mod example](../../content/scenarios/DUNGEON_CROSSINGS.md)
under `data.dungeon-crossing-v1`. Packages can change landing offsets, door
bindings, ordinary drop retention and presentation. Replacing an arrival
also requires the matching `data.layout-inputs-v1` declarations.

IMP-009 increment 2 adds [item/spell input contributions](../data/ITEM_SPELL_INPUTS.md)
under capability `data.item-spell-inputs-v1`. The existing checked folder/ZIP/loose
intake, add/replace/patch, required-reference recovery and menu lock apply. It
activates no item/effect providers or package code.

IMP-009 increment 1 adds [actor/character input contributions](../data/ACTOR_INPUTS.md)
under capability `data.actor-inputs-v1`. The same checked folder/ZIP and loose
intake, explicit omissions, candidate tickets and run-long locks apply. This adds
no executable activation or gameplay semantic provider.

IMP-008 increment 2 adds real [media exports/replacements](../data/MEDIA_REPLACEMENTS.md)
through checked `content` declarations, not previously retained manifest metadata.
The pre-menu Content Diagnostics button shows the actual rebuilt candidate and
its contributors/field winners. MOD's `discovery_generation` changes only on an
explicit rescan and distinguishes media payload source adoption from order/profile
edits. Existing dependency/profile/save/run-only/main-menu lock rules remain intact.

IMP-007 increment 1 adds real versioned CSV entries to manifest `content` and
loose DATA intake under [TEXT_CATALOGS.md](../data/TEXT_CATALOGS.md). MOD still
owns package identity/order and checked reads; no CSV activates package code or
changes profiles/preferences. Increment 4 now supplies the separate application
[preference definition/store/editor contract](PREFERENCES.md).

Increment 3 now supplies the separate
[DATA/menu publication contract](../data/DEFINITION_PUBLICATION.md). Validated
dependency planning is still distinct from candidate definitions, persistence and
actual menu commitment. The earlier increment boundaries below retain their scope;
the real DATA pipeline is no longer absent, while normal domain adapters and
executable/SAVE integrations remain unavailable until their owners deliver them.

`StartupController.mods` is an application-owned `mod_configuration.gd`, created
after CORE has selected and leased its storage root. It reads only that root's
`Mods/` and `settings/mod_profiles.json`. Standard, portable and explicit fallback
therefore have independent libraries and profiles. Missing Mods is an empty
library; discovery does not create it. No watcher, extraction or code execution
exists. DATA's application-scoped classic registry remains independent.

## Regional accounts

For a new character, place these three UTF-8 files together under
`Mods/Coast/` or at a supported ZIP root. Enable Coast before Continue.
Use `mod.json` for the manifest.

```json
{"manifest_version":1,"id":"coast","name":"Coast","version":"1.0.0","capabilities":["data.geography-inputs-v1","text-catalog-v1"],"content":["regions.json","bank.csv"]}
```

In `regions.json` supply the adding package's path. Keep the stable
local key `packs/coast#shore` across label changes.

```json
{"domain":"geography.inputs","path":"packs/coast","operation":"add","entries":[{"id":"shore","value":{"schema":"geography-inputs-v1","kind":"region","mappings":[],"data":{"name":"Shore","map_text":{"en":{"name":"High Coast"}}}}}]}
```

In `bank.csv` replace the five stock Character Sheet strings.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,character,en,detail.region,replace,en,false,false,,false,Land
text-catalog-v1,text-token-v1,character,en,detail.account,replace,en,false,false,,false,Savings
text-catalog-v1,text-token-v1,character,en,detail.loan,replace,en,false,false,,false,Debt
text-catalog-v1,text-token-v1,character,en,detail.due,replace,en,false,false,,false,Pay by
text-catalog-v1,text-token-v1,character,en,detail.empty,replace,en,false,false,,false,No deposits
```

Open **N → Gold**. A new character sees the four headings and
**No deposits**. Zero balances stay off the list. A later loose
`Overrides/bank.csv` with the header and a replacement row can change
the message again. `message.bank` is reserved for unavailable status.
The approved sheet and Inventory replacements receive no mutable ledger.
Regional membership grants no branch, access, deed, loan or starting funds.
Class and biography gold stays in ITEM. Use the same region set, origins
and unit when loading [these saves](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#regional-accounts).
Adding or removing regions mid-character requires a future migration.

## Discovery and manifests

`package_library.gd.scan(root)` returns `ok`, candidates and path/reason
diagnostics. Root inspection/enumeration failure returns `root_unreadable`, one
root path/reason and Retry / Continue without mods for this run / Quit. It never
claims descendants were inspected. Unreadable grouping subtrees have their own
diagnostic. Individual invalid packages are excluded; other packages remain.

Ordinary grouping directories recurse in sorted, case-sensitive path order,
without contributing priority. Any immediate case-insensitive `mod.json` entry
establishes a folder package boundary, including an invalid manifest or manifest
directory. Canonical spelling `mod.json` is required. Its descendants cannot be
independently discovered. Directory reparse points/junctions are skipped and
reported. Reparse points or hard-linked files inside installed folders reject
the package. The Windows adapter's read-only `inspect` operation uses native
attributes and file link counts; failure stays a failure. No native build pin or
dependency changed. This is checked disk access, not a hostile concurrent-file
mutation snapshot guarantee; changing installed content during the run is
unsupported. Each package reference rechecks its path components before reading.

ZIPs must have root `mod.json`. Wrapper folders get an explicit ZIP-root
diagnostic. Central and local entry names/flags/methods must agree. Supported
archives are single-disk, unencrypted, non-ZIP64 ZIPs with stored or deflated
entries. Reject malformed/bounded-directory failures, Unix symlink attributes,
escaping entries and ambiguous normalized paths before reading the manifest.
ZIP64/multidisk/encrypted/unsupported compression is diagnosed, not extracted.
Read manifest/resource payloads must match central-directory length and CRC32;
an incomplete/corrupt read is never reported as a successful empty resource.
Entry names must round-trip UTF-8 (ASCII is a subset). Both forms use UTF-8 JSON
objects without BOM; manifests are bounded to 1 MiB. JSON uses Godot's parser
dialect; duplicate object properties follow that parser's last-value behavior.
Unknown manifest fields are retained as metadata and confer no activation rights.

Required fields:

| Field | Version 1 contract |
| --- | --- |
| `manifest_version` | Numeric integer value 1; strings and booleans rejected |
| `id` | 1–128 lowercase ASCII letters/digits/`.`/`_`/`-`, first character alphanumeric |
| `name` | Nonblank string, at most 200 characters, no C0 controls |
| `version` | Three nonnegative decimal components without leading zeros; optional dot-separated ASCII alphanumeric/hyphen prerelease and build identifiers; maximum 128 characters |

**ID compatibility, 2026-12-12.** Author IDs using the grammar above.
The existing Godot 4.7.2 matcher also accepts one final LF after a valid ID
because `$` can match just before it. The LF counts toward 128 characters
and stays in the original String. CRLF, embedded LF, a second LF and
StringName inputs fail. This discrepancy is preserved for compatibility.
MOD compiles the expression once when the package library script initializes.
Manifest, dependency, capability and gameplay callers search each input
afresh. No IDs or matches persist in the validator. The matcher belongs
to the script and is recreated on a fresh load, independent of package
selection, candidate tickets, session scope and SAVE.

Optional `dependencies` is an array of objects with provider `id`, boolean
`optional` (default false), `order` (`provider_first` default or `presence_only`),
and optional `min` / `max` version strings. Optional `capabilities` is an array
of stable identifier strings. Discovery validates declaration shape and retains
the original values, including executable capabilities. It does not compare
versions, activate integrations or claim required executables are available.
Version comparison is defined below. Capability admission remains a later gate.

Candidates contain stable `id`, display `name`, `version`, `format` (`zip` or
`folder`), absolute source `path`, owner/format/path provenance, dependencies,
capabilities and the manifest. Projections return deep copies.

## Package-relative access

Normalize separators to `/` and paths to lowercase for lookup. Reject absolute
paths, empty/dot/parent components, control characters, Windows reserved device
names, colon/ADS/drive syntax, wildcard/metacharacters and trailing dots/spaces.
Normalized ZIP collisions reject the package. Folder lookup requires exactly one
matching component and rejects links/inaccessible entries before traversal.
`read_package_file(id, relative)` resolves only an eligible selected copy and
returns checked bytes and provenance, or failure. It cannot accept an arbitrary
filesystem package source supplied by a content reference. No exported-asset or
cross-package-reference authority is invented; dependency/export validation
belongs to the later planner/content adapters. Discovery never loads resources
or executes scripts.

## Duplicates and rescans

Resolve duplicates before dependency planning. `grouped`, `unresolved` and
`available` expose all eligible sources, required decisions and chosen sources.
`choose_copy(id, source, expected_set)` accepts only a currently listed source,
or empty source for explicit skip. `expected_set` is the sorted exact set of
lowercase absolute Windows paths, IDs and exact version strings. A stale request
is rejected. Format is implicit in the path; timestamps/hashes are not equivalence
inputs. Skip and chosen path are persisted transactionally. If writing fails,
the current pending choice remains available and the failure is visible.

`rescan` explicitly refreshes candidates and diagnostics, clears a root-level
run omission, preserves equivalent choices and removes changed choices. Changes
that leave duplicates require another decision; a unique remainder is ordinary
selection. New IDs appear disabled. Invalid packages never enter the eligible
set. No continuous monitoring occurs.

`continue_without_mods` is admitted only after root failure and returns a
run-scoped empty installed library. Profiles and enabled missing IDs are retained.
It never marks dependencies, DATA or SAVE compatible. Retry performs real
discovery again; a new application always attempts discovery.

## Profiles, drafts and persistence

The versioned JSON store contains `schema:1`, `next_id`, `profiles`, duplicate
`choices`, and `last_successful`. Profile IDs are `default` or monotonically
allocated `profile-N`; display names are independent of identity. Names must be
unique case-insensitively, trimmed, 1–80 characters and free of C0 controls.
Default remains named Default and cannot be renamed/deleted; duplicate it for
a custom editable identity. Create starts empty; Duplicate copies the selected
pending draft. Rename preserves pending entries. Delete requires explicit
confirmation, retires its draft/run skips, clears its matching history, and
selects Default. Failed management writes change no committed identity/selection.

Each profile's `entries` array contains unique stable IDs with boolean enablement;
array position is preferred order, including disabled and missing IDs. Missing
enabled IDs retain their position. Discovery-only rows append sorted, disabled
IDs without making a saved profile dirty. Editing materializes those rows in
the draft. Remove edits the pending profile permanently when Save succeeds;
Skip/Restore affects only that profile's run omissions and never its draft.
Switching profiles retains each pending draft and run omissions. Nothing is
implicitly saved or discarded when switching.

`save_profile` accepts unfinished selection, including unmet dependencies or
missing IDs. Saved profile, pending draft and run omissions remain separate.
The shared storage adapter stages/verifies bytes and performs the existing
flushed same-volume replacement. Failed staging/replacement preserves committed
bytes/state and pending edits. Orphan `.staged` files are ignored on restart.
Malformed/unreadable/unsupported stores are retained and require repair/Retry;
they are never quietly reset. Lease ownership remains CORE's process-held lease.

Launch selects a stored `last_successful` only if its profile still exists,
otherwise Default. Save, selection and discovery never advance this history.
The successful-menu history writer/lock now joins increment 3's checked CORE menu
commit boundary. No discovery/profile-only operation can pretend entry occurred.

## Deferred interfaces and acceptance gates

`selection()` projects saved/pending profiles, eligible sources, unresolved
duplicates, run skips and discovery outcome. `dependency_ready` reflects the real
planner; `data_ready` becomes true only at the checked menu commit. See the linked
publication contract for candidate preparation and required adapter availability.
The normal setup UI exposes this increment before actual main-menu entry even
when classic-source setup still needs repair. Profile persistence is independent
of that source selection. Rescan/edit actions are absent after actual menu entry.

Increment 2 delivers the planner below. Increment 3 consumes that real plan,
adapter schemas and bounded initial DATA fixtures, validates/persists Continue
choices and publishes/locks at actual menu entry with successful-profile history.
SAVE-017, IMP-007–010
schemas, export sharing and IMP-050/051 executable registration/lifecycle remain
owner integrations. An executable capability is metadata here, never a claim of
data-only compatibility or executable readiness. M1 remains open.

## Dependency planning — increment 2

`dependency_planner.gd.build(planning_input())` is pure MOD logic over validated
discovery metadata. The configuration owner supplies selected eligible copies,
enabled preferred rows, explicit run skips/duplicate skips, root outcome and
profile-scoped optional suppressions. No dependency facts are derived until all
duplicate choices and root recovery are resolved. Missing enabled IDs block
unless explicitly skipped; a root-level run-empty discovery choice does not
silently remove enabled profile entries or waive required dependencies.

Disabled or run-skipped dependents impose no constraints. Each enabled dependent's
declared provider is checked against eligible copies and the enabled set. Required
missing, disabled or incompatible providers produce blocking diagnostics with
dependent/provider IDs, source provenance, installed version, requested range and
reason. A compatible disabled provider is offered for explicit enablement only.
`enable_dependency(key, expected_revision)` sets that provider enabled, restores
its explicit run skip if needed, leaves other package enablement unchanged and
revalidates, including the provider's own prerequisites. An incompatible provider
cannot be enabled through this action. Ordinary profile enablement remains an
explicit separate request and can create an unfinished configuration.

Missing/disabled optional integrations are inactive without warnings. Enabled
incompatible optional integrations warn, stay inactive and add no edges. Compatible
enabled optional integrations are active unless suppressed. Presence-only
relationships still check availability/version but add no ordering edge, including
self-presence relationships. Every ordered active declaration adds a constraint
from provider to dependent; parallel declarations share a graph edge while
retaining separate relationship records. Required parallel edges cannot be
removed by suppressing an optional declaration.

### Version comparison

Keep increment 1's accepted manifest syntax. Compare core decimal components
numerically without integer conversion/overflow; build metadata after `+` does
not affect precedence. A release sorts after its same-core prerelease. Compare
dot-separated prerelease identifiers left to right: ASCII digits-only identifiers
compare numerically and sort before nonnumeric identifiers; other identifiers
compare case-sensitively by ASCII lexical order. Equal shared identifiers put
the shorter list first. Numeric prerelease leading zeros accepted by the original
manifest syntax compare by numeric value (`01` equals `1`); this is explicit
compatibility with the delivered syntax, not a new strict SemVer rejection rule.
Hyphens inside nonnumeric identifiers are ordinary ASCII characters, not signs.
Minimum is inclusive; maximum is exclusive. Empty/inverted ranges accept no
version. Prereleases have no extra exclusion rule: only the declared bounds apply.

### Validation, cycles and deterministic previews

`validate_dependencies()` returns value-only copies of `ok`, `revision`, profile,
current active `order`, blocking `errors`, optional `warnings`, relationship
`integrations`, active `constraints`, complete closed `cycles`, optional cycle
relationship keys `suppressible`, `sortable` and `proposed_order`; DATA readiness
is always false. `ok` is dependency validity only. It is not publication or menu
readiness. Invalid manual order produces `order` errors. Structural failures or
cycles prohibit previews; ordering errors alone can be repaired by sorting.

Cycles use provider-first graph arrows. For each graph constraint, a deterministic
breadth-first return-path search identifies participation in a cycle, including
self-cycles. Closed paths are rotated to the lexically smallest ID and deduplicated;
neighbors and reported paths have deterministic ordering. This reports full paths
and every participating optional edge, without claiming to enumerate the
exponentially many possible simple cycles in a dense graph. A remaining cycle
continues to block after any suppression.

Validation and sorting consume the exact same active constraints. Stable Kahn
sorting chooses the earliest preferred currently eligible zero-indegree ID at
each step. It preserves preference where constraints permit, with no claim of a
global minimum-inversion optimizer. `request_sort_preview()` retains an owner-held
proposal ticket with serial, configuration revision, profile and full canonical
input fingerprint. It never changes a pending order or enables a package.
Repetition replaces the prior ticket; old tickets cannot apply. The UI shows
the complete proposed active order and explicit Accept/Dismiss controls.

`accept_sort_preview(id)` verifies the retained ticket and current inputs, edits
only pending entries and revalidates. Enabled active slots receive the proposed
IDs while disabled/missing/run-skipped slots retain position. Discovery-only rows
are materialized as disabled pending entries on this explicit edit. Saved state
changes only via Save Profile. Dismissal preserves pending state. Repeated or
obsolete acceptance rejects without mutation. Profile/selection/order/run-skip/
duplicate edits, root choices, rescan and suppression changes invalidate previews
and consumer revisions; even an equivalent rescan requires a fresh preview.
Saving identical pending plan inputs does not invalidate their preview.

### Optional integration admission and run lifetime

A relationship key is `<dependent package ID>:<zero-based declaration index>`.
Its binding digest includes dependent installed source path, ID, version, exact
declaration and index. This distinguishes repeated declarations and rejects a
suppression inherited by a different source/declaration. Keys are plan-local
references, not persistent GAD-01 definition identities.

`suppress_optional(key, expected_revision)` admits only an optional ordered edge
participating in a current cycle. Required and unrelated optional declarations
cannot be suppressed. It records the matching binding for this profile/run and
revalidates. `restore_optional(key)` removes the omission and revalidates. Equivalent
rescans preserve matching suppressions; changed bindings become inactive as
suppression decisions and the new declarations are validated normally. Switching
profiles retains each profile's own run decisions; creating/duplicating a profile
does not inherit those decisions. Save Profile never serializes them; restart
clears them and rebuilds constraints from declarations.

Each relationship projection retains `active`, reason, declaration and provisional
`contributions_allowed` / `hooks_allowed` flags. These flags are meaningful only
in an `ok` plan. Consumers use `integration_allowed(key, consumer,
expected_revision)` (`consumer` is `contributions` or `hooks`), which denies
obsolete revisions, invalid plans, unknown relationships/consumer kinds and
inactive/suppressed integrations. DATA and executable-registration owners must
bind their dependent contributions/hooks to these checked relationship results
before activation. The fixtures verify admission denial, not execution of future
hooks or real domain contributions. No executable provider is activated here.

CORE startup validates the real MOD plan after classic-reader readiness and before
definition preparation. Invalid plans return dependency recovery. Valid plans
reach DATA's real candidate pipeline; absent domain adapters remain a truthful
unavailable result. Validate and Continue uses the checked increment-3 transaction
and its explicit unsaved-profile choices. Planning alone never persists edits,
publishes definitions, enters the menu, updates history or establishes a run lock.
Once locked, MOD rejects selection/profile/rescan/suppression edits and returns
the retained active plan/package metadata through title and character transitions.

## Controlled formula identity/order — IMP-006 increment 3

`formula_provider(id, expected_version, integration)` attests that the exact selected
enabled package/version appears in the current valid resolved MOD order. An
integration key must pass existing `hooks_allowed` eligibility. RULE uses this
read-only result for preflight before selecting the last valid replacement in
that order. It does not use registration arrival order or a separate priority.

This boundary does not load package scripts or admit executable providers. The
initial Callables are application-supplied controlled fixtures; actual executable
capability admission, trust, runtime cleanup and sandboxing remain IMP-050/051.
Explicit omission removes a provider's entire formula-hook contribution for the
run and revalidates; it does not silently disable its package or bypass its other
requirements. Registry registration/winners lock with the actual menu entry.

# IMP-009 faction/quest input contributions

`data.faction-quest-inputs-v1` supplies checked data-only envelopes through the
existing folder/ZIP/package readers and `Overrides/` capture. New definitions use
`packs/<origin-package>`; replacements explicitly target existing resources and
retain original identity. Same basenames across unrelated packs remain separate.
See [FACTION_QUEST_INPUTS.md](../data/FACTION_QUEST_INPUTS.md) for source/list/table
operations, mappings, references and the separate QUEST validator.
No package code or custom command activation is added.

## Author a quest pack

**Automatic New Game registration.** See the complete folder, ZIP, CSV
and loose examples in [opening_pack.gd](../../tests/opening_pack.gd).
Use the faction-quest inputs capability and add this field beside
`data` on a quest value in the same envelope.

```json
{
  "startup_v1": [
    {"id":"watch","definition":"packs/daybreak#watch","after":["brisienna"]},
    {"id":"chart","definition":"packs/daybreak#chart","after":["watch"],"required":true}
  ]
}
```

Supply both definitions in this example. Patch the entire array to
change registrations. An empty array removes those additions. Provide
manifest dependencies for foreign targets and prerequisite providers.
IDs and targets must each be unique. Unknown fields, broken references,
duplicates and cycles reject the candidate. Built-ins are tutorial
(optional quest-022, repeatable) and brisienna (required quest-021,
once). Replace their programs at the same IDs. Keep one-time policy in
the definition. No script hook or LaunchQuest replacement is involved.

Use giverless programs with a nonempty entry. Keep immediate work local
to the quest, including journal, story, clocks, visibility, messages,
locked prompts and forward legacy answer tasks. Put consequences and
world interaction on later deadlines and events. Full command admission
still applies. Dependencies run first, then content order and stable ID.
An optional activation failure warns once. A blocked registration uses
its own requirement, so a required dependent can prevent play. A fault
after commitment enters covered recovery. Adding registrations never
retrofits a saved character. Keep active definitions compatible or
restore the previous provider before retrying a load.


See [messages and answers](../quest/DEFINITIONS.md#messages-and-answers)
and [the Lantern locale fixture](../../tests/quest_play_cases.gd). Add
`text-catalog-v1` capability and include your CSV in `content`. For a
new test locale also supply a font profile and `locale-fonts-v1`.
The fixture's `fr` profile is deliberately limited and unlisted.

Use collection `quest-text` and [Templates.key](../quest/message_templates.gd).
For `packs/lantern.pack#watch` the title is `packs_slantern.pack_hwatch.title`,
the question is `packs_slantern.pack_hwatch.42` and the second answer is
`packs_slantern.pack_hwatch.42.answer.west`. IDs longer than 128 characters
use `q.` and the full key's SHA-256. Caption rows may be reordered or have
identical text. Never translate the answer ID or target task. Use variant
zero for a single brace string. Encode alternate variants and controls
with [text-author-v1](../data/TRANSLATION_AUTHORING.md), numeric ordinals,
the same ordered controls and the required references in each affected
variant. [Macro table](../data/STRUCTURED_TEXT.md#scoped-expansion).

In a trusted tool after menu publication, use the same read-only preview
as the occupied-shop check. Here `registry` is `providers.definitions`.

```gdscript
const Catalog = preload("res://scripts/quest/definition_catalog.gd")
var report := Catalog.preview(registry, registry.content_ticket(),
    "packs/lantern.pack#watch", "42", 0, "fr",
    {"player":"Ada", "resource.host":"Éloi"})
print(report)
```

Inspect `kind`, `source`, `diagnostics`, `tokens`, `clue`, `policy`, `answers` and the answer-to-task `links`.
Missing input or an excluded variant fails without starting a quest.
A broken QBN target or malformed CSV rejects preparation. A well-formed
translation with incomplete wording falls back within its locked winner.
Rescan after repairing the named contributor. Restart to replace gameplay
content. This example grants no script, offer or SAVE permissions.

Start with the [Lantern folder](../../tests/fixtures/quest/Lantern/mod.json)
and its [complete contribution](../../tests/fixtures/quest/Lantern/quests.json).
Put the folder under `Mods` in a disposable review profile, or put both
files at the root of a ZIP there. Use the same `manifest_version` 1,
`content` array and `data.faction-quest-inputs-v1` capability. Assign your
own package ID and update its `packs/<id>` references. Declare required
providers in `dependencies`. Use a distinct stable local ID for every
definition. The basename of the JSON file can be the same in other packs.

1. Use a complete quest string and its physical line count, including a
   final blank line if present. Use literal JSON escapes for newlines.
   See the [grammar and built-ins](../quest/DEFINITIONS.md) and the
   [legacy equivalent](../../tests/fixtures/quest/lantern-legacy.txt).
2. Use v1 `add` to create a list with a complete source, matching rows,
   index and explicit targets. Replace that list alone by patching its
   entire `data` object. Envelope `replace` replaces **the whole resource**.
   Existing shipped records keep their original receipts and mappings.
3. For targeted list changes use the patch below. Edits in one array run
   in order. Add supplies all six fields, patch supplies only changes,
   remove needs only the entry ID. A removed entry can be added anew.
   The example leaves the existing row with a changed minimum.

```json
{
  "domain": "faction-quest.inputs",
  "path": "packs/lantern.pack",
  "operation": "patch",
  "entries": [{
    "id": "offers",
    "value": {
      "list_edit_v1": [
        {"op":"patch","id":"first","fields":{"minReq":4}},
        {"op":"add","id":"extra","fields":{
          "target":{"path":"packs/lantern.pack","id":"after"},
          "group":"FightersGuild","membership":"M","minReq":1,
          "flag":"0","notes":"A second entry"
        }},
        {"op":"remove","id":"extra"}
      ]
    }
  }]
}
```

4. In setup choose Rescan Mods, enable the package, then Validate and
   Continue. Choose Save and Continue or Continue for This Run. All added
   and changed scripts must validate, including unlisted ones. A syntax
   error, invalid reference or unavailable command blocks entry.
   Content Diagnostics shows package, logical file, record, field,
   physical line and column. A zero position means an envelope declaration.
   Repair the complete source, keep the physical line count in sync and
   choose Retry. A captured loose override requires restart to change.
5. After commitment, the [QUEST reader](../quest/DEFINITIONS.md#read-boundary-and-lifetime)
   can inspect `packs/lantern.pack#lantern` and `packs/lantern.pack#offers`.
   The example exercises validation only. It creates no title option,
   offer, active quest or journal entry. Script providers cannot be
   activated through this manifest.

### Journal entries and objectives

Use ordinary `@quest:journal@1` operations in the approved quest format.
Place the metadata in QBN, outside tasks. The shipped
[A Watchful Eye](../../content/faction_quest/StreetWatch.txt) links the
shop where work began. The [Clue fixture](../../tests/fixtures/quest/clue.txt)
demonstrates replacement, removal and explicit disclosure. For example,

```text
objective 1 trail
objective 3 trail
objective 4 trail remove
map-link 1 road exact
map-link 2 rumor partial
```

The number identifies a journaled QRC message. Use one objective and
one link at most per message. A slot is a stable symbol. The first
successful journal operation for each ID sets, replaces or clears the
slot. Earlier text stays readable. Repeating that ID cannot reactivate
a removed objective. Author a new message ID for each new update.
The active header shows the current update separately from the log.
Supply terminal summaries through `ending success`, `ending failure`
and, only where allowed, `ending abandoned`.

Only a bound Place site is eligible. A text-only role cannot be linked,
and a partial role cannot request exact precision. A link never grants
knowledge. Give a separate authorized reveal where intended. Partial
opens a region. Exact requires independent WORLD disclosure, including
the building when applicable. A translated mention, matching name or
shared pixel cannot become a target. Keep old message IDs, placeholder
contracts and variants compatible. Use the ordinary quest-text key for
`title` or a message ID. Missing compatible text keeps recorded wording.

### Guild jobs

Start with [the hall list](../../content/faction_quest/HallWork.txt) and
[a complete job](../../content/faction_quest/ColdDraft.txt). Use a unique
pack ID, a public DisplayName, a required giver, immediate support and
QRC 1000, 1001 and 1002 for offer, refusal and acknowledgment. Run the
acknowledgment in the entry task, after commitment. Keep a reachable
ending. Use the shipped example's issuer building to finish on exit.
Generated people and successor changes cannot be staged at offer time.
Use the existing quest pack schema and declare cross-package dependencies.

On a list, `guild_v1` maps each playable entry ID to a rule object.
An empty object imports its minimum. Omit the key for structural-only
entries. A quest may occur only once in one list, including aliases.
The same target in two lists gets one slot. The first eligible source
supplies the terms. Use the same one-time policy everywhere.
This patch adds a member job to the stock hall list, assuming the pack
also supplies `packs/lantern.pack#copy` as a repeatable job.

```json
{
  "domain":"faction-quest.inputs", "path":"packs/dfu", "operation":"patch",
  "entries":[{"id":"hall-work","value":{"list_edit_v1":[
    {"op":"add","id":"Copy","fields":{
      "target":{"path":"packs/lantern.pack","id":"copy"},
      "group":"MagesGuild","membership":"M","minReq":0,"flag":"0","notes":"A transcript",
      "guild_v1":{"actual_rank":0,"standing":5,
        "outcome":{"quest":"packs/dfu#blue-chalk","selector":"latest","status":"success"}}
    }}
  ]}}]
}
```

Use `op: patch` with `fields.guild_v1` to replace one complete rule or
null to disable that offer. Use `{"op":"remove","id":"Copy"}` to remove
the row. To replace an entire list, patch its complete `data` object
and supply the corresponding `guild_v1` map. Envelope `replace`
replaces the whole resource, including unrelated records in that path.

* Use MagesGuild, FightersGuild, HolyOrder, KnightlyOrder,
  GeneralPopulace (thieves), DarkBrotherHood, Vampires, Witches or
  a custom FACT group ID. N means outsider, M means member. P is
  reserved for prospects. Holy Order members also match their own
  T/A/D/J/K/R/S/Z row for Akatosh, Arkay, Dibella, Julianos, Kynareth,
  Mara, Stendarr or Zenithar respectively.
* Imported 0–9 checks rank except that N/0 has no minimum. 10–100
  checks standing. Typed `rank`, `actual_rank` and `standing` replace
  that minimum. Rank values are nonnegative integers, standing is an
  integer from −100 to 100. All declared checks must pass, including
  equality. Only `rank` can use level. Use `latest` for the last committed
  success, failure or abandoned outcome of the specified definition.
  Missing history never matches. A missing definition blocks publication.
* Flag 1 marks a one-time job. Flag X or `mature: true` requires the
  separate mature preference. Optional `defer_ms` is a positive game
  time interval up to 31,536,000,000 ms. Recontact the same representative
  and request work before expiry. A completed ordinary display closes
  permanently for that request. Finish the live decision before saving.
* Translate the public title with `Templates.key(id,"title")`. The
  selected ID stays fixed even when two names coincide. Replace HUD
  `guild.gettingQuests1`, `guild.gettingQuests2` (first name),
  `guild.quests.empty`, `guild.quests.occupied`, `guild.quests.lost`
  and `guild.settings.picker` through the normal text catalog.

### The Sky Ledger

[The Sky Ledger](../../content/faction_quest/SkyLedger.txt) uses an
outcome prerequisite in the shipped hall list. After A Cold Draft,
the job binds an exact destination, starts the clock, offers passage on
exit and records the weather on arrival. See [the grammar](../quest/DEFINITIONS.md#weather-releases-and-arranged-transport)
and [owner table](../quest/COMMANDS.md).

To try the spell variant, copy the [GuildSignal folder](../../tests/fixtures/quest/GuildSignal)
with its [manifest](../../tests/fixtures/quest/GuildSignal/mod.json) and
[quest patch](../../tests/fixtures/quest/GuildSignal/signal.json) into
your disposable profile's Mods folder. Enable `guild.signal` before
starting play. The quest keeps the original key and changes the job to
**The Guild Signal**. Use a character who knows Fire Dart. Visit the
Gothway Garden desk after completing A Cold Draft. Take the job, step
outside, accept the free transfer and release the learned projectile
outdoors at Daggerfall before the deadline. A successful release pays
nine gold. Save at a settled boundary after leaving the conversation.

Patch the complete `data.text` and its `line_count` together. Keep message
and branch references consistent, including the exact map link. Choose
explicit alternate towns so a desk in the first target town still works.
Set the clock from the route. Use the locked prompt for passage and
keep the ordinary route available. Without an actual owner publication
a marker, a map preview or a prepared spell cannot complete the job.
The example has no media dependency.

[The installed review](../../tests/quest_action_cases.gd) adds a ZIP with
a dependency on `guild.signal`, then a loose patch. The ZIP changes the
source filter to an item. The final definition restores learned casting,
changes the destination, reverses general marker preference and pays
eleven. Its additional Cloudy condition uses a matching TIME weather
override. Use collection `quest-text`, key `packs_sdfu_hsky-ledger.1011`
and the original `resource.road:string:plain` placeholder to localize the
question. Use `text-author-v1` with the four ordered `justify_center`
controls. Preserve the meaning of any exception. The mod can select the
declared spell-price waiver only. No package command can register a script,
grant a service, waive general costs or bypass placement authority.

### Pay a guild job

**Save compatibility, December 27.** Keep qualified IDs, definition source,
command providers and versions, authored branches and referenced profiles
stable. Text catalog translations and independent record order can change.
A replacement QBN, QRC, definition metadata or winning gameplay source can
change the fingerprint even when the title stays the same. Changing an item
profile or provider also needs compatible ITEM data. Restore the original
inputs before retrying. Restart after changing loose files. A package
cannot supply a save validator, execute a saved type, claim an escrowed
unit or authorize session readiness.

The [payload check](../../../design_docs/development/evidence/IMP-038-1-PAYLOADS-2026-12-27.md#mod-support)
uses the folder's 15 gold, the dependent ZIP's 17 and the loose winner's
19. [Native play](../../../design_docs/development/evidence/IMP-038-3-RECOVERY-2026-12-27.md)
keeps the agreed amount and the specific escrowed unit. Save after
leaving the conversation. Use K → Actions to Check an uncertain operation,
Retry an eligible refusal or Claim an outstanding item. Post-job claims
remain in History while the next job runs. Replacing a caption cannot
turn an earlier payment into another award. Use the save-slots keys
`result.loaded`, `result.committed`, `result.quest_deferred` and
`result.quest_state` for feedback. A wait does not certify a commit.

The [reference check](../../../design_docs/development/evidence/IMP-038-2-REFERENCES-2026-12-27.md#mod-support)
also reconstructs the occupied hall in a disposable editor session.
You can translate the title through `quest-text`, reorder independent
entries or rename the target faction while preserving its stable ID,
provider mapping and rules. The earned line still records what was paid.
Keep the original quest source, command versions, guild and speaker
bindings, required item profile and marker assignment available. Removing
the loose winner leaves a different job even if the translated title is
identical. A moved or conflicting required marker cannot be replaced with
a nearby slot. A missing optional map entry can stay hidden. It cannot
satisfy the job. Restore the matching publication and retry the original
generation in a fresh process. Packages cannot opt into review or resume
a suspended action.

Start with [Blue Chalk](../../content/faction_quest/BlueChalk.txt). Keep
its QRC numbers and edit the offer, objective and ending along with the
terms. Put the following before the tasks in QBN, replacing its existing
reward declarations. Keep `ending success 1004 collect` and the call to
`@quest:reward@1 inspection` in `task collect closing`.

```text
reward-v1 inspection copy standing issuer 5
reward-v1 inspection seal standing issuer 5 after=copy
reward-v1 inspection honor gold player fixed 19
reward-v1 inspection fletching item player charter-arrow 3 silver post
```

This is [The Sealed Charter](../../tests/guild_offer_cases.gd). Its
`lantern.pack` folder supplies the script with 15 gold and ordinary
arrows. The dependent `Night.zip` changes the complete script data to
17 gold and silver arrows. The loose patch raises the price to 19.
Each layer also changes the offer and objective. The ZIP registers `charter-arrow` under `item.construction`,
using the profile of `dfu-item-131` with `materials` set to `["silver"]`
and `default_dye` to `silver`. It also assigns the new ammo priority 0
and the old ammo 5 in `combat.archery`. Without those additions use
`dfu-item-131 3 - post`. The chapter checks its own standing. Both
increases apply to the designated neighbor, including after resignation.
Open K then N and use Actions to claim the arrows, even during another job.
Remove `post` for immediate admission and mandatory collection if full.

For a cost, try these rows in place of the entire block above. The fee
is additional. The player sees the actual tender before consenting.
Only a shortage chooses `unpaid`. A stale preview can require another
confirmation. Use `coins` instead of `tender` to exclude letters.

```text
reward-v1 inspection dues pay issuer 6 tender 1
reward-v1 inspection thanks standing issuer 1 when=dues:paid
reward-v1 inspection short standing issuer -2 when=dues:unpaid
reward-v1 inspection decline standing issuer -1 when=dues:refused
```

See the [format and limits](../quest/DEFINITIONS.md#ordered-rewards).
Use `quest-text` for titles and quest lines. Replace `hud` keys under
`reward.` with the matching typed placeholders in
[reward_text.gd](../quest/reward_text.gd), for example `reward.post`
with “Your silver arrows await you in History.” Keep the collection
directions accurate. Earned lines keep their committed wording.
These are data declarations. A mod cannot supply a payment callback,
create currency through the public inventory, or enable a legacy command
by naming it here. Test with a fresh pre-offer save and the intended
locked content. Keep all required definitions available after acceptance.

### Social jobs

Start with [A Watchful Eye](../../content/faction_quest/StreetWatch.txt)
and the disposable [Lantern and Night setup](../../tests/quest_pack_cases.gd).
Use a required immediate-capable giver, a real objective and accurate terms.
1000 and 1001 are offer and refusal. Present acceptance through the entry
task. Use [the existing clue declarations](../quest/DEFINITIONS.md#messages-and-answers)
for information. Optional 1005 is active spoken news, 1006/1007 are
post-failure/success news and 1008/1009 are success/failure greetings.
The two localized decision IDs for this offer are `yes` and `no` in
`quest-text`, for example `packs_sdfu_hstreet-watch.1000.answer.yes`.
Keep the offer focused on the job and its terms. The old `hud/talk.work.save`
warning has retired. Translate capture refusals in `save-slots` as described
under [Pay a guild job](#pay-a-guild-job).

A folder or ZIP with capability `data.faction-quest-inputs-v1` can
declare the following patch in its manifest's content array. It can also
be a loose JSON file in Overrides. This example limits the merchant job
to redemption work with one game hour for recontact.

```json
{
  "domain": "faction-quest.inputs",
  "path": "packs/dfu",
  "operation": "patch",
  "entries": [{
    "id": "work-merchants",
    "value": {"list_edit_v1": [{
      "op": "patch", "id": "Watch",
      "fields": {"minimum": -40, "maximum": -10, "defer_ms": 3600000}
    }]}
  }]
}
```

* Address your own quest by a separate path and ID in the list target.
  On addition, `social_v1` maps the case-sensitive entry key to these
  extra fields. Use list edits to change individual fields or JSON null
  to clear an extra field. Removal also clears that entry's policy.
* Stock Work uses Commoners, Merchants and Nobility. Membership N, M or F
  tests the giver. Flag 1 must agree with the one-time script policy.
  X requires mature content. The independent live CORE preference
  `quest/mature` defaults off. Explicit boolean `mature` controls the
  entry requirement. No visual preference grants quest access.
* Without explicit gates, standing at least minReq passes. Below 10,
  actual level at least minReq also passes. Explicit `level` starts at 1.
  `minimum` and `maximum` are inclusive signed bounds from −100 to 100.
  Combine these tests with AND unless `either` is true and both a level
  and a reputation test exist. Duplicate eligible lists keep their
  sources with a single chance per quest. Keep offer terms consistent
  across lists. The first eligible row supplies the terms.
* Default `owner` is `actor`. With `establishment` or `organization`,
  a current authorized service provider of the same faction may present
  compatible terms on fresh contact. A named person or bound room cannot
  be silently changed. `defer_ms` starts at settlement. Omit to end the
  opportunity on a completed display and close. `expiry_ms` limits
  outcome greetings and news after settlement of the result. Durations
  are 1–31536000000 game milliseconds. `repeat` counts successful greeting
  presentations, default one. `retain` keeps revealed clue topics and
  `reveal` publishes the displayed follow-up as a topic. Both default off.
* [The live fixture](../../tests/quest_play_cases.gd) installs a second
  merchant source through Lantern. Night.zip adds its minimum and a loose
  patch adds its maximum. The policy course also installs Shift and Trial.
  No new executable mod capability, filesystem access or trusted callback
  is required. A read-only preview cannot spend, start or award a job.

### Run a data-only interaction

The [errand](../../tests/fixtures/quest/errand.txt) and its
[follow-up](../../tests/fixtures/quest/return.txt) use the same quest
envelope. Add local IDs `errand` and `return` to the Lantern folder or
change the schedule operand to your own package. The
[fixture builder](../../tests/quest_pack_cases.gd) shows folder creation,
a dependent ZIP patch and a final loose replacement. For a script patch
supply the whole new `data` including text and line count. The last data
writer supplies the complete program. Unrelated list fields, mappings and
originating IDs retain their separate winners.

Use `Start: required deferred repeat` to allow an already identified
giver to be outside the loaded room. Bind only that actor with
`Person host giver`. A native `task visit event consume talk` claims
one Talk activation when its clicked and other leading conditions match.
Use `observe` to share a confirmed interaction. Put a reset or a scheduled
follow-up after `say` to run it on continuation. Replace DisplayName and
literal message lines in the desired language. Rebuild in a fresh setup
to change the locked plan. [Execution and lifetime](../quest/EXECUTION.md)
lists the supported commands, policy defaults and SAVE limits.

A trusted gameplay requester still has to supply the character, giver and
faction. Installation creates no activation or launch command. The
`town-placed-quest-read` crossing selector supplies that request in disposable
storage. The original Lantern still requires unavailable generation and
reward providers. Its fixed clock runs in the controlled owner course. Executable providers and the author inspector are later
integrations.

### Give the errand a deadline

Add [courier](../../tests/fixtures/quest/courier.txt) and
[receipt](../../tests/fixtures/quest/receipt.txt) to the same envelope.
Retain the IDs `courier` and `receipt` or update the cross-references.
The clerk accepts an early or late return. The Journal binding (K by
default) reads the current deadline and earned results. Edit the clock,
the three deadline messages, the late branch and the ending references
together. See [timed authoring](../quest/DEFINITIONS.md#timed-authoring)
for exact units, route options, readers and writers, repeat gates,
controlled providers and import limits.

The [fixture builder](../../tests/quest_pack_cases.gd) changes the
three-minute folder clock to two minutes in Night.zip. The loose program
then selects one minute and earns an extra translated late entry.
Revalidate and publish the whole locked plan before starting play.
Native history retains completed one-time jobs. Use a disposable
character for this review.

### Bind a destination

Use the [complete threshold program](../../tests/fixtures/quest/threshold.txt)
as a new quest record named `threshold` alongside the existing offers.
The issuing clerk fixes both the room and town. The player can already
be in the room when the quest starts. Only leaving and returning through
the specified entrance fires the return message. Example lines from
the final loose variant follow.

```text
Place destination site {"kind":"settlement","tiers":[{"scope":"remote","type":2,"sites":["packs/classic#place-04329"]}],"reveal":"exact","temporary":true}
Clock journey site destination 2 5 cautious inn foot activation
cleanup site
```

Keep the matching `task journey deadline` and place the reveal operation
at the exact point where the player earns the information. Supply hint
text in the QRC and award it with Say or Journal. For text or regional
disclosure use wording appropriate to that precision. A map read, time
estimate or location predicate never grants knowledge.

[The installed example](../../tests/quest_pack_cases.gd) builds Lantern
as a folder with text disclosure. Night.zip depends on Lantern and patches
the quest's data to partial. The loose data patch narrows the selector to
type 2 and grants temporary exact precision. The [gate](../../tests/fixtures/quest/gate.txt)
has two members on the same quest marker. The builder demonstrates
capacity four in the folder, three in the ZIP, two in the loose winner.
Reducing it to one requires another compatible slot. The letter uses
a separate item marker with a second named option. Rebuild the complete
data object, including line count, at each layer. Retain the original
path and entry ID and declare the dependency in the ZIP. Re-enter setup
and repair rejected content before play. A locked session cannot hot-swap
its layout or quest model.

[Clue](../../tests/fixtures/quest/clue.txt) uses three markerless geographic
records with equal localized search aliases. Only the exact one appears
in Find. The selected travel route still requires an independently valid
WORLD approach. [Scout](../../tests/fixtures/quest/scout.txt) illustrates
ordered tiers and cross-region selection. [Annex](../../tests/fixtures/quest/annex.txt)
uses a markerless room and two copies of one block in different authored
layouts. See [place fields and import
limits](../quest/DEFINITIONS.md#places-and-crossings) and
[owner lifetimes](../quest/EXECUTION.md#logical-sites-and-placement).
Use a disposable profile and an authorized CORE start. Data does not
start a quest automatically or install an executable provider.

### Connect a role to a real owner

Read the [bound grammar](../quest/DEFINITIONS.md#bound-resources) and the
[pack builder](../../tests/quest_pack_cases.gd). Keep both the stable
`path#key` and the local role names when editing an existing quest. Rebuild
the entire `data` field with the corrected line count. Leave unrelated fields
alone. The winning field's provider receives missing-reference diagnostics.
A damaged target must be fixed in its own domain.

1. In the Lantern folder, [Dispatch](../../tests/fixtures/quest/dispatch.txt)
   gives one protected readable. Its recipient is the clerk. [Copy](../../tests/fixtures/quest/copy.txt)
   has the same display title and a different entry ID. Reordering either
   declarations or labels cannot bind the other copy.
2. In dependent Night ZIP change `#clerk` to `#assistant`. In
   [Tower](../../tests/fixtures/quest/tower.txt) change the second legal
   guide point from Z −42.2 to −42.3. Leave the shared guard marker in place.
3. In Overrides retain Night's person, allow `read`, add a `used` handler and
   change `permanent` to `reclaim`. Use Z −42.1 for Tower. Localize
   `quest-items/deliver` with `Donner {count:string:plain}` to exercise
   [Library](../../tests/fixtures/quest/library.txt). The count comes from
   reviewed units. Keep the token intact.

At the next authorized start, speak to the other clerk first. Only the
selected recipient can take the linked book. Review the numbered stacks,
select or cancel, then return to the same recipient. A disabled dependency
or broken reference must be repaired before publication. These definitions
grant neither Luau nor trusted GDScript an executable owner capability.

### Attach a faction to a clerk

Use the folder's existing `data.faction-quest-inputs-v1` permission. Add this
entry to the Lantern pack at `packs/lantern.pack`. Keep the key unchanged on
rename or reorder. No numeric ID is required.

```json
{
  "id": "chapter",
  "value": {
    "schema": "faction-quest-inputs-v1",
    "kind": "faction",
    "mappings": [],
    "data": {
      "metadata": {"type": 4, "name": "Clerks", "sgroup": 1},
      "defaults": {"rep": -2},
      "parent": {}, "allies": [], "enemies": [], "flats": [],
      "line": 0, "field_lines": {}
    },
    "fact_v1": {
      "normalize": true,
      "guild": {
        "group": "clerks", "variant": "east",
        "skills": ["medical", "etiquette"],
        "rows": [[0, 22, 4], [10, 23, 5]]
      }
    }
  }
}
```

* In a dependent ZIP, patch the complete `data` field. Set `defaults.rep` to
  −1 and `parent` to `{"path":"packs/dfu","id":"faction-41"}`. Preserve
  unrelated fields. A later `fact_v1` patch cannot repair a bad parent.
* A loose patch may replace the whole policy. Try rows
  `[[-1,10,10],[0,11,10]]` with the applicant's permanent skills. Give a
  second faction `{"normalize":false}` to keep its value across a boundary.
  A separate provider may set `{"provider":"packs/lantern.pack#chapter"}`.
  See [policy fields](../data/FACTION_QUEST_INPUTS.md#fact-gameplay-publication).
* In the arrival policy, set the [InnStaff](../../tests/fixtures/InnStaff/staff.json)
  clerk slot's `affiliation` to
  `{"mode":"exact","id":"packs/lantern.pack#chapter"}`. Keep the other
  clerk on a different key. Other modes are `classic`, `building` (the
  authorized room's faction), `people`, `court` and `none` (optional numeric
  `social`). Give successors their own bindings. This grants no service role.
* Add [Standing](../../tests/fixtures/quest/standing.txt) as a complete
  quest. Use a trusted start with that exact actor and chapter. At −1 the
  ordinary minimum fails. A reaction of at least −20 permits the refusal.
  After one normalization the issuer can sign. The fixture uses
  [these winners](../../tests/quest_pack_cases.gd) and
  [this occupied route](../../tests/quest_fact_cases.gd).

Repair missing targets at the contributing source before restarting the
profile. Enable the folder before the dependent ZIP. Content stays locked
during play. Replacing a definition does not reset saved facts. No Luau or
trusted script receives write authority through a data declaration.

For a propagated example, keep the ZIP parent at 41. An authorized
`dfu` delta of +2 to Fighters now adds +1 to the chapter, moving the
clerk from refusal to signing and qualifying the next row. With the
original independent parent this route misses the clerk. A direct
change to 41 still affects only Fighters.

To give another faction (`fixed`) a separate policy, let the folder put
neighbor first in `data.allies`. Replace its complete data in Night with
allies `[{},{"path":"packs/lantern.pack","id":"chapter"},{"path":"packs/dfu","id":"faction-201"}]`.
In a loose JSON file under Overrides use this patch.

```json
{
  "domain":"faction-quest.inputs", "path":"packs/lantern.pack",
  "operation":"patch", "entries":[{"id":"fixed","value":{
    "politics_v1":{"capacity":4,"policies":{"patron":[
      {"path":["allies"],"weight":1,"divisor":2,"round":"nearest","repeat":false}
    ]}}
  }}]
}
```

Once the third slot expires, +1 to fixed via `patron` gives just the
chapter +1, including after load. To preserve self add a second route
with empty path and weight and divisor both 1. See
[political inputs](../data/FACTION_QUEST_INPUTS.md#political-inputs) for
capacity, ordered holes, biography selection and border replacement.
This content supplies rules. Only a trusted gameplay owner can cause
a transition or submit the actual consequence.

### Configure a hall and initiations

To use the chapter above at a real hall, enable Lantern first. In a ZIP
depending on `lantern.pack`, patch the provider. This deliberately changes
the Mages Guild hall organization in this profile. Leave the hall's opening
hours, attendant assignments and underlying service restrictions intact.

```json
{
  "domain":"faction-quest.inputs", "path":"packs/dfu", "operation":"patch",
  "entries":[{"id":"faction-40","value":{"fact_v1":{"provider":"packs/lantern.pack#chapter"}}}]
}
```

To target one authorized placed representative instead, use a placed
`service` with capability `guild`, explicit contexts and providers, and
an exact affiliation mapping to the organization. Changing a merchant's
display name or affiliation alone never creates a representative.

A loose patch to the chapter can supply the following complete `fact_v1`.
Also define a neighbor guild with group scribes, variant south, capacity 2
and the same rank IDs. The eligibility check uses permanent skills. The
north chapter starts a new member at Copyist. At review, a member without
the neighbor's Illuminator rank can still qualify for the top row under
highest selection. Use contiguous to require every intermediate row.

```json
{
  "guild":{
    "group":"scribes", "variant":"north",
    "skills":["illusion","mysticism"], "rows":[[0,22,4],[1,25,10],[2,30,15]],
    "rules":{
      "base":"membership-v1", "admit":[3,43,34], "entry":1,
      "review":2, "select":"highest", "retain":0, "capacity":2,
      "resign":true, "cooldown":2,
      "ranks":[["novice","Novice"],["copyist","Copyist"],["illuminator","Illuminator"]],
      "requires":{"admit":["packs/lantern.pack#neighbor","novice"],
                  "copyist":["packs/lantern.pack#neighbor","illuminator"]}
    }
  }
}
```

The [installed example](../../tests/guild_overlay.gd) also sets the
neighbor's `resign` to false. Translate titles with HUD keys such as
`guild.north.copyist`. When group and variant differ, confirmations
also show the variant. Translate it with `guild.variant.north`.
Retain IDs across renames. For a separate secret
guild, use the following rules with a [supported initiation](../../tests/fixtures/quest/child.txt)
published as `invite` in the folder. One exterior lock earns three points.
Two reach the threshold. After a minute the initiation can start even
indoors. A failure or authored abandonment allows fresh deeds two minutes
later. Set retry to −1 for a single opportunity.

```json
{
  "base":"membership-v1", "retain":0,
  "recruit":{"weights":{"exterior-lock":3}, "threshold":6, "minutes":1,
             "context":"anywhere", "quest":"packs/lantern.pack#invite", "retry":2}
}
```

See [all fields](../data/FACTION_QUEST_INPUTS.md#membership-rules) and
[delivery and recovery](../quest/EXECUTION.md#guild-initiations). The
example quest ends immediately. Author a playable task and its own prompts
for a longer initiation. Executable providers remain outside these data
permissions, including for trusted scripts. Restricted Luau has no owner
or file capability here. IMP-050/051 retain provider qualification.

### Political updates

For a repeatable example use the Lantern pack above and add this entry
in its faction-quest file. Leave the actor without a numeric alias.
The enemy direction matters.

```json
{
  "id":"harbor",
  "value":{
    "schema":"faction-quest-inputs-v1","kind":"faction","mappings":[],
    "data":{
      "metadata":{"type":7,"name":"Old Harbor","power":8,"race":0,"ruler":1,"flags":16},
      "defaults":{"rep":0},"parent":{},"allies":[],
      "enemies":[{"path":"packs/dfu","id":"faction-201"}],
      "flats":[],"line":0,"field_lines":{}
    },
    "fact_v1":{"region":"packs/classic#region-23"}
  }
}
```

In the dependent Night ZIP patch `packs/lantern.pack` entry `harbor`.
Copy the complete data above into the patch and change the name to
North Harbor. Add this sibling to that data field.

```json
{"politics_v1":{"participant":{"active":true,"order":-10,"bank":"Nord",
  "immune":false,"bonus":20,"news":true}}}
```

Use a loose file in Overrides to change the odds. This small example
intentionally replaces the entire border list with one pair. To retain
the stock pairs append this pair to the list from
[baseline()](../world/province_borders.gd), as the maintained route does.

```json
{
  "domain":"faction-quest.inputs","path":"packs/dfu","operation":"patch",
  "entries":[{"id":"province-borders","value":{
    "data":{"pairs":[["packs/classic#region-17","packs/classic#region-23"]]},
    "simulation_v1":{"battle":100,"replacement":100,"bonus_divisor":100,
                     "minutes":30000,"ally_divisor":100}
  }}]
}
```

For reproducible names, copy the full `name_banks` field from
[biography](../../content/char/biography.json) into a loose patch on
`char.biography`, path `policy`, ID `stock`. Set Nord to
`[["Ul"],["ric"],["Hel"],["ga"]]`. This is a shared input affecting
other future Nord names too. Both initial generated king and successor
will be Ulric Ulricsen with different ruler IDs.

For custom English wording install this loose CSV. Other locales can
supply the same keys and placeholders in their catalogs.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,hud,en,talk.politics.declaration.spoken,add,en,false,false,first:string:plain|second:string:plain,false,The fleets of {first:string:plain} sail against {second:string:plain}.
text-catalog-v1,text-token-v1,hud,en,talk.politics.declaration.notice,add,en,false,false,first:string:plain|second:string:plain,false,The fleets of {first:string:plain} sail against {second:string:plain}.
```

Use the same pair of placeholders for victory. Succession uses first,
successor and title. Use `talk.title.1` etc. for the title labels.
Start a new game after publication. At the first 38-day boundary Harbor
can declare against Daggerfall. Ask Any news in either region. To isolate
that answer in a test town, the [Talk policy](#configure-talk) accepts
`{"local_news":false,"questions":[5,0,50,0,5,0,0,0],"allowance":2}`.
This disables the competing shop lead and changes response and repeat
rules. It does not force stock speech. In an active quest use
`condition @quest:political@1 packs/lantern.pack#harbor succession`
with an [explicit response](../quest/DEFINITIONS.md#command-contracts).
Changing a display name preserves the key. Changing participation, borders
or schedule can invalidate existing saves. Repair rejected contributors
before Retry. No executable package hooks or live configuration edits.

### Regional conditions

To test an opt-in quarantine, save the following as Overrides/quarantine.json
in a disposable profile before startup. Alternatively list that JSON in
a folder or ZIP manifest with capability `data.faction-quest-inputs-v1`.
Use only one regional_v1 winner, combining desired fields in that object.
The example deliberately guarantees a demonstration in region 17.

```json
{
  "domain": "faction-quest.inputs",
  "path": "packs/dfu",
  "operation": "patch",
  "entries": [{
    "id": "province-borders",
    "value": {
      "regional_v1": {
        "areas": {
          "packs/classic#region-17": {
            "plague": {"start": 100, "guard": false, "recovery": 100}
          }
        },
        "closures": [{
          "region": "packs/classic#region-17",
          "service": "train",
          "kind": "plague",
          "phase": "ongoing"
        }]
      }
    }
  }]
}
```

Start a new character. On the first diplomacy pass the plague begins.
Ask **Any news?** at a local settlement. Training still uses ordinary
checks until the second pass and resumes on the third. The placed
trainer in the test inn requires the InnStaff fixture. Changing the rule
cannot create a trainer, award a lesson or override staffing and hours.

For the tested alternative, add `"coven":"packs/dfu#faction-428"` beside
plague and add `"variant":2,"temple":-2,"audience":["packs/classic#region-17","packs/classic#region-18"]`
inside plague. Override the notice and speech with a loose CSV.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,hud,en,talk.regional.plague.beginning.2.spoken,add,en,false,false,first:string:plain,false,The plague has reached {first:string:plain}.
text-catalog-v1,text-token-v1,hud,en,talk.regional.plague.beginning.2.notice,add,en,false,false,first:string:plain,false,The plague has reached {first:string:plain}.
```

Use the same key shape for other kinds and phases, including inactive
for the end. The first placeholder names the source province. Add
second for the persecuted temple. The service denial uses HUD
`placed.quarantine` without placeholders. See [policy fields](../data/FACTION_QUEST_INPUTS.md#regional-policy)
and [quest filters](../quest/DEFINITIONS.md#command-contracts). An
incompatible locked policy rejects an older character at preflight.

With a daily market installed, add `"price_news":["packs/classic#region-17"]`
beside closures to post local changes between low, high and normal.
Use `talk.regional.price.low.0.spoken` and `talk.regional.price.low.0.notice`
for arrival in Low, with the first placeholder for the province. Change
low to high or normal for those bands. The stock market updates daily. News is opt-in.

### Configure Talk

A data-only package can patch `world.arrivals` at `packs/ph#entrance`
with capability `data.dungeon-crossing-v1`. See the executable
[folder, Night.zip and Overrides example](../../tests/talk_mod_cases.gd).
It creates only disposable files. Enable the provider before the dependent
archive. Loose files apply last. An example patch follows.

```json
{
  "domain": "world.arrivals",
  "path": "packs/ph",
  "operation": "patch",
  "entries": [{
    "id": "entrance",
    "value": {
      "talk": {
        "pause": false,
        "allowance": 2,
        "practice": 2,
        "topics": {
          "packs/night.streets#west": {
            "kind": "place",
            "label": "Old Gate",
            "context": "West",
            "region": "packs/classic#region-17",
            "answer": "The western gate is open."
          }
        }
      }
    }
  }]
}
```

Use the [policy and complete stock tables](../data/talk_policy.gd) for the
defaults. Patches replace individual options and whole topic rows by stable
ID. Set an optional topic to JSON `null` in a patch to withdraw it. Never
reuse its ID for a different subject. Duplicate captions retain different
identities and use public context and a stable ordinal. Supply distinct
context strings. Use `place`, `person`, `item` or `organization` for an
about question, or `news` for a spoken rumor. Label and answer are required,
literal and 1–512 characters. The optional region and faction are qualified
DATA references. Organizations require a faction. For rumors the faction
restricts the audience and `common: true` opts into the suppression check
when a faction is present. Optional `expires` is an absolute calendar
millisecond, zero for no deadline. Region and expiry restrictions also
apply to specialists.

* `categories` is a nonempty unique subset of `general`, `place`,
  `person` and `work`. Use the following as the talk object in the example
  above to select merchants, enable the picker and make daily checks.
  `{"work_roles":[1],"work_odds":100,"castle_odds":0,"work_refresh":"daily","referral":"first","work_picker":true,"work_retry":false}`
  Stock roles are [0,1,3], odds are 25 percent for each path and
  `work_refresh` is `visit`. Both odds accept 0–100. An empty role set
  disables ordinary checks. Boolean `child` excludes an additional placed
  slot. Boolean `castle` marks an eligible castle placement including a
  separately authorized successor. An ordinary miss still takes priority.
  Default `referral` is `uniform`. The picker defaults off. Automatic
  retry defaults on for pre-settlement site exhaustion only.
* `local_news` enables the public local lead. The stock rumor
  weights are `quest_weight` 50 and `ambient_weight` 1. Each accepts 1–100.
  `suppress` and `mark` are percentages. `regional` accepts `uniform` or
  `nearest` (squared map pixel distance, first eligible record breaks ties).
* `pause` defaults on, subject to the existing global UI pause preference.
  `return_menu` defaults off. Back revalidates the original menu.
  `allowance` and `practice` take 0–100. A zero disables useful nonexempt
  replies or linked practice respectively. `cadence` takes 1–100 and counts
  committed options starting with the first. Only a linked tone can earn
  practice. `same_building`, `related` and `spymaster` are boolean exceptions.
* `hard` is the exclusive refusal boundary. `bands` is three increasing
  inclusive greeting boundaries. `duration` takes 1–31536000000 game ms.
  `groups` maps social IDs −1 through 10 to columns 0–4. The columns in
  `polite`, `blunt` and each of eight `knowledge` rows are Commoners,
  Merchants, Scholars, Nobility and Underworld. `questions` has eight
  entries. Signed modifiers and greeting boundaries take −100 through 100.
  Replace entire tables. Do not rely on a partial array being padded.

For text, add HUD CSV keys with the existing text-token codec.
With `text-catalog-v1` capability, declare `subject:string:plain` for
`talk.ask.general.blunt` and write `Describe {subject:string:plain}.`
The dependent ZIP can add `fr` with `{subject:string:plain} est où ?`.
Use `replace` in a loose CSV to change that same locale's answer. The
[fixture](../../tests/talk_mod_cases.gd) shows both files. For mapped
`talk.record.ID` variants match the actual numeric ordinal and
[required names](../data/STRUCTURED_TEXT.md#scoped-expansion). Examples are
`talk.here`, `talk.record.7205`, `talk.location` (plain string placeholders
`where` and `region`), and `talk.ask.general.normal` (`subject`). Use
`talk.packs_snight.streets_hwest.label` and the corresponding `.answer`
for this example. Escape underscores as two underscores before mapping slash
to `_s` and hash to `_h`. Long names use [the shared encoder](../ui/talk_words.gd).
A translated locale needs a published font profile. The classic frame has
baked captions. For those replace the image together with its highlights.
Use explicit image targets `talk.window`, `talk.options`, `talk.categories`,
`talk.up`, `talk.down` and `talk.merchant` with the ordinary media export contract. Keep the
320×200 composition, two option strips, four category strips and 9×152
arrow proportions. No executable hooks are needed.

For the innkeeper, patch the same `talk` object. These are the defaults.

```json
{
  "tavern_order": ["room", "talk", "food", "goodbye"],
  "tavern_keys": {"room":"R", "talk":"T", "food":"F", "goodbye":"G"}
}
```

Supply either complete field. Each action must appear once. Bind distinct
uppercase A–Z keys by action, independent of order. Room activates on press.
The others click on press and act on release. Escape and controller Back
remain available. `return_menu` applies to Talk completion.

Add optional HUD catalog entries `talk.tavern.room`, `talk.talk` (shared),
`talk.tavern.food`, `talk.tavern.goodbye`, `talk.tavern.room.unavailable`
and `talk.tavern.food.unavailable` without placeholders. Specific access
reasons such as `placed.closed` take precedence. The `talk.tavern` image
target uses a captioned 130×44 panel or proportional enlargement in stock
order. Keep row hits at x 5, y 5/14/23/32, 120×7 in original pixels.
Changed labels or order use an opaque, wrapping interior with the selected
frame. Missing or incompatible geometry uses text controls.

The [disposable InnStaff variation](../../tests/keeper_cases.gd) assigns
an explicit `lodging` service with capability `inn`, establishment ownership,
hours `[0,1]` and an authorized deputy, beside an actor-owned trainer.
Hours use local time with an exclusive end. Installed order, panel and
Lodging caption survive later loose key and meal-caption edits. See
[placed slots](../../content/geography/MAPS.md#placed-people-package).
Only authorized providers can open this menu. A caption, image, shortcut
or position cannot grant a room or sell a meal.

The loader rejects malformed records or unresolved required references
before publication. Repair the named contribution and prepare again.
An older candidate cannot be committed after rescan. Locked gameplay uses
the published snapshot. Restart for loose changes and keep matching content
for saved actors, refusals and marks. This supplies no script privileges,
quest offer or service authority. IMP-050/051 remain open.

### Configure guild services and recovery

For [guild jobs](#guild-jobs), route the desired desk to `quests`
inside `guild.rules.benefits.routes`, for example
`"guild-802":["quests","Manuscripts","P",-1,-1]`. The original enchanter
now offers work with P. Use the same policy for any other desk meant to
serve that group. The resolved service ID controls dispatch.

The optional sibling of `guild.rules` below is from
[the installed example](../../tests/guild_offer_cases.gd). Its northern
chapter uses level substitution even though its guild default disables
it. Standing is checked with the chapter. The neighbor receives the
authorized consequence binding. Neither field changes the speaker's
affiliation. Use full winning faction IDs. [The Sealed Charter](#pay-a-guild-job) uses this target at settlement.

```json
{"offers": {
  "level":false, "variant_level":true,
  "standing":"packs/lantern.pack#chapter",
  "target":"packs/lantern.pack#neighbor"
}}
```

Include this `benefits` object inside the complete three-rank northern
chapter's `guild.rules` in the hall example. Resolve the faction region
to `packs/classic#region-17` in the same `fact_v1`. Patch the complete
field each time. A loose override can replace an earlier package policy.

```json
{
  "base":"order", "materials":["iron","steel","silver"],
  "pieces":["dfu-item-102","dfu-item-103"],
  "rooms":1, "ship":2, "rest":0,
  "trainer":["medical"], "member":75,
  "repair":5, "partners":["packs/dfu#faction-41"], "limit":2,
  "gates":{"armor":2,"house":2}, "overrides":{"armor":1},
  "routes":{
    "guild-63":["armor","Choose Armour","R",2,1],
    "guild-802":["house","House","H",2,-1],
    "guild-801":["repairs","Mend","S",0,-1]
  }
}
```

The role 63 service appears at rank 1. Press R for armor or S to resign.
The other two routes require ECON providers for fulfillment. HUD text key
`guild.service.armor` replaces the caption for the locale. Use an added
row such as the following in a text catalog with the normal header.

```csv
text-catalog-v1,text-token-v1,hud,en,guild.service.armor,add,en,false,false,,false,Select Armour
```

For an optional southern chapter, retain a required faction definition
and include this `optional_v1` value beside the complete `guild` at join.

```json
{
  "mode":"active", "origin":"lantern.pack", "group":"scribes",
  "variant":"south", "ranks":["novice","copyist","illuminator"]
}
```

To withdraw the membership definition, keep the faction and rule, change
mode to `inactive` and omit the guild and its provider. Any required link
must still resolve. A pending obligation prevents this recovery. To restore
access, supply the original compatible guild and choose `reactivate`.
Simply returning with `active` leaves a saved inactive row dormant. Never
remove required standing. New factions may opt into initialization using
`"initialize":"standing-default-v1"`. Neither option bypasses content locks
or authorizes scripts. See [exact fields](../data/FACTION_QUEST_INPUTS.md#guild-benefits).

### Make quest recovery readable

An authored failure follows its ending even if a required message needs
retry. Put lasting public updates in `@quest:journal@1` and supply a
summary with `ending failure`. Unrevealed branches stay private.
Omit `ending abandoned` for protected quests. Declaring it still requires
safe disposition from each responsible owner. Unsupported providers block
admission before the first operation. No command or label can force an
ending, forgive an outstanding transfer or grant scripting privileges.

Use the existing text catalog to translate the Journal. For example,
place the following in a disposable `Overrides/recovery.csv` and start a
fresh process. The [occupied recovery case](../../tests/quest_play_cases.gd)
exercises this override alongside the folder, ZIP and loose quest patch.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,recovery,en,quest.resource,replace,en,false,false,,false,Une ressource est indisponible.
```

See [stock labels](../../content/text/recovery.csv). Keep the
`number:string:plain` placeholder in `quest.notice`. Keep picker labels
short enough for the classic list and include the instance number in
notice translations. Retry, Check result and Abandon quest use stable
actions independent of text. A replacement HUD must acknowledge the
visible announcement as described in the
[recovery contract](../quest/EXECUTION.md#recovery-controls-and-delivery).
Scripted inspection and isolated author starts remain future integrations.

### Configure the book reader

Use `data.readable-v1` with the [works catalog](../../content/items/works.json).
For example, to restore counted pages use this patch.

```json
{"domain":"readables.works","path":"catalog","operation":"patch","entries":[
  {"id":"reader","value":{"mode":"paged","scroll_step":16}}
]}
```

The default `mode` is `scroll`. Its default `scroll_step` is 24 logical pixels.
Choose an integer from 1 through 64 so even the smallest body cannot skip
a passage. The example keeps 16 ready for a later patch setting just
`mode` to `scroll`. Installed patches and then loose overrides replace
only the supplied fields. Omission in a complete record selects defaults.
Invalid values reject preparation. Correct the indicated contribution and
retry setup. No reader preference changes the work, price, edition or SAVE
compatibility. The active publication stays locked during play.

Keep the [complete layout shape](../../../design_docs/development/evidence/PH-SPECIAL-READING-2026-12-20.md#authoring-and-recovery).
Existing layouts without mode now scroll. The validated `fields.page`
rectangle remains required and reserved, painted only in paged mode.
Keep `previous`, `next`, `exit`, translated reading messages, title, body
and colors independent of the Journal profile. Submit `journal_edit` alone.
Replace the frame via `reading.book` and cues via `reading.open`,
`reading.turn`, `reading.exit`. Custom layouts use plain paper unless a
replacement frame resolves. Supply labels that fit the control rectangles.

An edition patch replaces an entire locale. Give each section a unique
stable anchor and literal text. Reuse an anchor only for corresponding
passages. Optional images use validated exports with provider, key, alt,
caption, required and standalone fields. A plate and its caption precede
the text. Standalone art gets more space in flow and its own page in paged
mode. A missing optional image shows the alternative or placeholder.
A missing required image skips that edition. Fallback tries the selected
locale, declared base, then classic source. No edition means the copy
stays with the player and reading is unavailable. See the
[Harbor fixture](../../tests/reading_inventory_cases.gd).
There is no page or scroll-step count cap. Existing intake bounds remain
4096 sections and 262144 characters per authored edition, including captions
and alternatives. Text cannot execute scripts or grant item access.

### Replace the Journal view

For the `journal` window, declare `data.readable-v1`. Patch
`readables.works`, resource `catalog`, record `reader`. The complete
view registration below selects a paper canvas. A book uses
`reading.notebook` through the media resolver, with a 320×200 aspect.
All geometry is in logical pixels.

```json
{"domain":"readables.works","path":"catalog","operation":"patch","entries":[
  {"id":"reader","value":{"journal":{"view":"paper","body":[31,39,236,135],"paper":"41352b","ink":"ffdf77","shadow":"201800"}}}
]}
```

For a named edit, replace the entry's value with
`{"journal_edit":{"search":"H","shortcut":"search"}}`. Use this field
alone. The last whole view wins. Then apply each named target in enabled
order, with the last value for each target winning. All views expose
body, ink, shadow, paper, highlight, category, exit, search, add, map,
shortcut, categories, search_enabled and add_button.
Body is [x,y,width,height] inside (10,38)–(310,176), at least 150×70.
Use six hex digits for colors. Choose distinct uppercase A–Z shortcuts
except J and K. Defaults in the order above are N, E, F, A and M.
The optional top button invokes search, category, exit or add. Required
actions remain available through standard focus, pointer and key
routing. Edits grant no callbacks, note reads, quest writes or travel.
The configuration is locked for play. Fix rejected targets or conflicting
bindings in setup. Failed frame preparation offers Cancel and an explicit
built-in layout for this opening, keeping the same parent and data.
See the [installed example](../../tests/quest_pack_cases.gd).

Stock omits Search and the Add button. To show both and reorder the cycle,
use this as the reader's patch value.

```json
{"journal_edit":{"categories":["active","history","messages","notebook"],"search_enabled":true,"add_button":true,"search":"H","add":"B","highlight":"fffad0"}}
```

- Supply a permutation of all four IDs. Default order is active, history,
  notebook, messages. The initial K/Log and J destinations stay fixed.
- `search` and `add` remain key strings. For older profiles a supplied
  Search key or Search shortcut implies enabled unless the boolean overrides
  it. Slash follows Search availability. A disabled Search shortcut is
  invalid. Results cover only disclosed titles, earned text and notes.
- `add_button` controls the button independently. An Add shortcut requires
  that button. Neither option removes keyboard, pad, title or gap creation.
  Highlight controls the note header. Body ink also applies to selected text.
  Use `creation.parchment`, `creation.dialog.yes` and `creation.dialog.no`
  for dialog media. Existing HUD routes decide which messages are published.

Use recovery catalog keys `journal.active`, `journal.history`,
`journal.notebook`, `journal.search`, `journal.enter`, `journal.remove`,
`journal.confirm`, `journal.map` and the other `journal.*` defaults in
[recovery.csv](../../content/text/recovery.csv). `journal.history` now says
Finished Quests. Translate `journal.messages`, `journal.unknown_place`,
move/remove captions and `journal.header` including its six plain-string
placeholders. Month and ordinal labels use the status catalog. Keep labels short.
Personal notes and search terms remain literal. No text substitutions
can supply identity, answer policy, confirmation or permission.

### Give a quest foe evidence

Use the [Tower death example](../../tests/fixtures/quest/remains.txt)
in the Lantern pack from the previous section. The
[grammar](../quest/DEFINITIONS.md#bound-death-rules) describes its group,
milestone and item rules. Start it through an authorized quest requester.
Installing the pack alone starts nothing.

1. The Lantern folder defines two physical roles and a shared one-death
   objective. Both actors have the same public label. The `arrived`
   milestone must precede death. To require both members, change
   `target` to 2. To allow earlier deaths, omit `after`.
2. The dependent Night ZIP patches Tower's data, preserving its origin
   and changing `credit` from `any` to `player`. Use the `missed` local
   for a fallback task. Credit and evidence are independent. The `group`
   test overlay changes the winning rule to `any` and the target to 2.
   It unlocks the later book on `wounded and setDown` so the second
   actor can remain alive until the return trip.
3. The loose patch converts `proof` to permanent on ending. Take it,
   leave, then drop and recover the parcel outdoors. The task grants
   `note` to the same body. Taking the note triggers `seal`. Both later
   units are reclaimed on ending. The body keeps unrelated loot.
4. To translate the pause action, replace `play.retry_remains` in the
   recovery text catalog. The recovery fixture uses `Overrides/remains.csv`
   to change only this English slot to `Reessayer la preparation`.
   Keep the action and placeholder declarations
   unchanged. For optional death feedback preserve the public
   `name:string:plain` argument in `play.enemy_death` and provide
   `play.enemy_unknown` without a name. The saved preference defaults off.

See [the package writer](../../tests/quest_pack_cases.gd) and
[the playable consumer](../../tests/classic_dungeon_cases.gd). Disabling
Lantern invalidates its dependent ZIP. Repair a bad profile at the source
of that data field, then retry publication. No folder, ZIP, loose script
or command declaration can impersonate the session death provider. These
rules add no Luau or trusted GDScript permissions.

### Configure a merchant

Copy [MerchantExchange](../../tests/fixtures/MerchantExchange) into
`Mods/MerchantExchange`, enable it and restart with a new character.
The same files can be zipped with `mod.json` at archive root. Install
only one copy of a package ID. Enter First Class Supply Store in
Gothway Garden during opening hours. Its shelves require an available
clerk. Sell opens a combined view, shares each shelf's ITEM quantities
and accepts no player category. Select quantities, open Buy, inspect Details and try Yes. Yes commits a current, affordable offer.

Declare `data.loot-v1` and add a merchant to `item.loot:catalog`.
Use a stable profile ID. Patch `stock-sources.types` with the complete
type map because a patched top-level field replaces the previous field.
Keep independent occurrence IDs. The character, establishment, provider
and shelf are different identifiers. A combined service needs an
establishment owner. Actor services cannot inherit another actor's
stock. Use placed service hours and `world.arrivals` building policy
for opening times. Chapter entry and service entitlements remain with
[FACT](../data/FACTION_QUEST_INPUTS.md#guild-benefits).

| Field | Author contract |
| --- | --- |
| `pairs` | Ordered [group, percent modifier] rows. Group IDs reference explicit `stock-sources.groups` construction pools. Empty pairs and guarantees with zero recipe chance give a valid empty shelf. |
| `accept` | Distinct buyer group numbers matched to resolved structural item mappings. An empty list is an explicit refusal. Changing pools alone never grants resale. |
| `guaranteed`, `recipe` | Ordered construction IDs and one percent roll for a recipe. Supply full typed inputs for new items. |
| `days` | Positive absolute-day interval, 1–36500. Missed days produce one replacement on authorized access. |
| `require_staff`, `combined` | Require an eligible provider for the shelf, or also offer shelf goods from the establishment's Sell option. |
| `sold` | Default `{"mode":"retire"}`. The example reserves resale for the same seller at this establishment for two days, restricts goods to the listed profiles, shares actual quantities, requires RULE-021 terms and retires expired goods. The seller variant binds the receiving fixture. |

Use `stock-sources` for explicit clothing, book and merchandise groups,
the weighted household bands, excluded zero-roll transport slots,
inclusive oil range, typed recipe/magic pools, trap/spellbook profiles,
soul values and refresh intervals. See [source and rounding notes](../../content/items/LOOT_PROVENANCE.md#merchants-and-occupied-furniture).
Retain the structural mapping of a sellable template. Stock never
automatically includes every installed item.

The sample HUD catalog changes the semantic Select label. Classic
buttons have baked lettering. For a text layout patch
`item.equipment:profiles` record `stock-view` with an accent such as
`eed284`. Keep action IDs `mode-info`, `mode-select`, `trade-action`, `clear` and `exit`.
Use the bound inventory controls so stale layer, item, custody, rank and
reach checks remain active. Loose top-level patches win last. Repair
the file named by a rejected reference, rescan and Retry before entry.

### Configure quotes

- Patch the complete `regional_v1` object of
  `faction-quest.inputs:packs/dfu#province-borders`. Preserve existing
  mapping, closures and news as needed. The example's `prices` starts
  at 850 thousandths, steps every second absolute day and increases
  by a factor of 52/50 on a rise. See [defaults](../econ/market.gd).
  Integers range from 1 through 100000, with signed offset including
  zero and days limited to 36500. Keep floor, initial range and ceiling
  ordered, thresholds inside the bounds, fall at most scale and rise
  at least scale. Unmapped regions cannot quote. Start a fresh game
  after changing locked terms.
- Patch `stock-sources.pricing` in `item.loot:catalog`. For example
  `{"condition":"durable-ratio","buy_min":7,"sell_min":3,"fee":2}`
  scales the constructed value once by remaining durability when a
  maximum exists. Stock uses `ignore`. Fee applies once to purchases
  after the minimum. Fee and independent minima accept 0–1000000000.
  [Coefficients](../rule/trade_price.gd) accept 0–1024. Use a positive
  base factor and a quality scale greater than the center. Rounding
  defaults to `truncate-shift-v1`. Use `floor-quality-v1` to floor
  only the signed quality adjustment. Other formulas require [registered
  providers](../rule/FORMULA_DISPATCH.md#imp-037-trade-hooks).
- In [capacity and tender](../../content/items/capacity_tender.json)
  keep a physical gold `merchant-letter` with explicit issuer and
  nanokg weight. Supply a complete `merchant-rates.regions` object
  with exact WORLD references and positive [local, face] lots.
  A pair [3,2] spends two face units per three local units. No
  suffix matching, inferred rates, bank withdrawal or change.
- Localize `talk.trade.review`, `changed`, `recovery`, `details`,
  `summary`, `remove`, `next`, `yes`, `no`, `fee` and other
  [review keys](../ui/trade_review.gd) under the same prefix.
  Keep labels short and state what Yes will exchange. Both inventory views use the same scrolling confirmation,
  safe No and fresh input after a change.

### Configure settlement

Add [z-seller.json](../../tests/fixtures/MerchantExchange/z-seller.json) after
`store.json` in the example manifest to buy candles back at First Class
Supply Store. The base example deliberately buys nothing. The variant
accepts group 9 and keeps only profile `dfu-item-253` at the establishment's
`record-00652` for two days. Use a stable shop fixture record in each
applicable room. A missing match cannot receive a sale. The seller alone
can buy back the actual item at a new RULE-021 price. Unlisted goods
retire. Set `sold` to `{"mode":"retire"}` for the ordinary disposition.

Patch the complete optional `exchange` object on the shop profile.
Omitted properties use [these defaults](../data/merchant_policy.gd).

- `forms` accepts `["coin"]`, `["letter"]` or both in that order for
  purchases. Exact coverage only. No merchant offers change.
- `payout` accepts `auto`, `coin`, `letter`, `manual` or `split`.
  Manual starts with coins. Use Details to switch, or switch directly
  from a blocked payout. Only split accepts a nonzero `split` field,
  the integer percentage 1–99 paid as coins rounded down in local units.
  Both portions must be positive and exactly representable.
- `funding`, `delivery`, `sale_source` and `proceeds` default to
  `carried`. A `wagon-` context requires a unique live bound inventory
  with current ITEM access, capacity and applicable tender permission.
  Stock has no such provider. A name cannot create storage or authorize
  account spending.
- `practice_divisor` from 1 through 1000000000 awards the whole
  quotient of goods value in local units, capped at 1000000000 before
  CHAR saturation. Zero selects stock. See [trade.practice](../rule/FORMULA_DISPATCH.md#imp-037-trade-hooks).
- Replace `inventory.trade.gold`, `inventory.trade.paper` and
  `inventory.letter` through normal media targets. Localize
  `talk.trade.letterOfCredit`, `letter`, `issuer`, `issuer-<id>` and
  `remaining` in the HUD collection. Observer failures cannot undo a sale.

## Effect customization

See [the supported effect policies](../../content/magic/README.md#imp-058--interception-and-continuation).
An enabled folder, dependent ZIP and loose overrides participate in
the ordinary DATA candidate. Unsupported execution, timing or geometry
rejects the candidate. Alternate clocks need explicit compatible IDs.
A content lock never hot-swaps active behavior. No script privilege,
filesystem capability or migration hook is added.
