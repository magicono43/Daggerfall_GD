# QUEST static definitions, version 1

[Quest execution](EXECUTION.md) consumes these definitions without
reparsing them. The reader intentionally retains its static-only contract.

IMP-028 Increment 1 covers QUEST-001, 005 and 006 and the input side of
008–011, 020 and 023. [DATA v1](../data/FACTION_QUEST_INPUTS.md) owns source
identity and resolution. [Author steps](../mod/README.md#author-a-quest-pack)
and [the sample](../../tests/fixtures/quest/Lantern/quests.json) use the
normal package reader.

## Read boundary and lifetime

The existing faction/quest adapter prepares a private `definition_catalog.gd`
during reference validation. It uses final detached winners from this ticket,
including ITEM kinds and the selected construction policy. It never reads a
peer validator's working index. Built-ins are installed before parsing. The
candidate borrows table indexes once, resolves local references in a second
pass and checks scheduled starts before publishing any index. Parser objects,
temporary calls, reverse start edges and reference projections die after
validation. The adapter keeps the original list membership keys alongside
the shipped receipt profile to distinguish stock from new memberships during
revalidation. Failed final validation, discard and candidate replacement
release derived definitions. Unchanged setup may reuse the same checked
ticket. DATA commit transfers ownership under CORE's existing reservation.
Retiring the registry releases the adapter. There is no idle update.

Use the current session's `core.actors.definitions` registry or the same
application registry at title. Hold the originating registry and its ticket
together. Tickets alone have no meaning across application lifetimes.

```gdscript
const Quests = preload("res://scripts/quest/definition_catalog.gd")
var ticket = registry.content_ticket()
var q = Quests.read(registry, ticket, "definition", "packs/lantern.pack#lantern")
var meta = Quests.read(registry, ticket, "inspect", "packs/dfu#quest-088")
var list = Quests.read(registry, ticket, "list", "packs/lantern.pack#offers")
var cmd = Quests.read(registry, ticket, "command", "@quest:say")
var pool = Quests.pool(registry, ticket, [{"list":"packs/lantern.pack#offers","entry":"first"}])
```

Check `ok` before reading `value` or `slots`. DATA detaches one result.
The complete identity is domain, originating package and stable local key.
The provider of the winning text can differ. A definition contains source,
metadata, spans and a model. The runner can consume `model.tasks` and each
task's ordered `commands` directly. Call ordinal is zero based. Message
keys are decimal strings. Message bodies are literal arrays of lines.
Inspection separates blocking `issues` from advisory `warnings`. An unused
variable carries its declaration span and does not invalidate a definition.
Spans use one-based physical lines and columns with exclusive end columns.
A command span is keyed by `command:<task>:<ordinal>`. The script's original
bytes and line endings remain with DATA. Entry values carry eligibility
metadata. Per-field winners are in `list.value.fields`, falling back to
`data`. The caller supplies only eligible list/entry pairs. Each distinct
quest contributes one slot in first qualifying order with all qualifying
sources. Missing or unavailable requested entries fail the read.

### Admission

* Every authored quest addition or changed source is required, including
  unlisted scripts. New list memberships and scheduled starts require fully
  validated targets. Required failures block the whole plan. Repair, disable
  explicitly or use a permitted omission, then rebuild. Structural errors
  and dependencies still apply. A semantic reference failure offers no
  per-line omission.
* The [pinned DFU source inventory](../../content/faction_quest/PROVENANCE.md)
  was shipped for structural inspection, including its two historical lists.
  Unchanged receipt-matching stock is inspected even when unlisted. An
  unsupported stock script can stop at its first unbound instruction.
  Inspection exposes its title, provider and rejection, never an executable
  prefix. Existing stock rows remain visible with their individual status.
  An explicit new reference cannot use this exception. The only validated
  pinned script is `packs/dfu#quest-001`. Neither historical list grants
  an offer. Two [adapted programs](../../content/faction_quest/PROVENANCE.md#opening-adaptations-2026-12-27)
  also pass under quest-021 and quest-022. Their final winners must pass
  complete validation. Raw quest-255 and quest-257 stay inspection-only.
  The original [A Watchful Eye](../../content/faction_quest/StreetWatch.txt)
  and three social lists are required shipped additions, as are the
  [hall list](../../content/faction_quest/HallWork.txt) and its four jobs.
* All reads report `runtime_available=false`. Generation must bind concrete
  entities, sites and inventory later. A valid selector with no match is a
  generation failure. See [runtime admission](EXECUTION.md#admission) for the
  separate capability result. Publication runs no gameplay effects.
  The existing dungeon flag owner retains its 64 booleans per character.
  Read references do not give scripts permission to write them.

### Guild selection

The [guild index](definition_catalog.gd) projects only explicitly
[authored rows](../mod/README.md#guild-jobs). Read `guild` by FACT group
under a locked ticket. The two original inventories and structural
FightersGuild examples declare no playable work. A desk validates the
current predicates and submits all qualifying list/entry pairs to
`Catalog.pool`. The first qualifying source supplies terms and must
remain eligible. The other sources do not increase the draw weight.
Publication checks required programs including linked starts for
unsupported commands, cleanup, events and resource shapes. A missing
live handler blocks generation. Never try the next job.

### Social selection

A ticketed `social` query by social group returns admitted memberships.
The list query retains winning requirements and field sources. Use
[the pack guide](../mod/README.md#social-jobs) for entry edits. Social
targets require an immediate required giver and QRC 1000 and 1001.
Speculative selection excludes generated people and staged successors.
The live provider checks the full command and resource closure before
selecting a job. Distinct quest IDs each have one chance, even if many
lists qualify. The first qualifying source in publication order supplies
the terms. A retry must still have those terms and a qualifying source.

## Source grammar

Use one complete UTF-8 string inside v1 `data`. The optional BOM affects no
line numbers. CR, CRLF and LF are normalized only for parsing. A trimmed line
beginning with a hyphen is a comment. Blank lines delimit message blocks.
Keep a space on an intentionally empty literal line. No inline comments or
trailing unparsed command arguments are accepted.

The native format begins with `QuestFormat: 1`. Omit that header for the
supported DFU import. Both use one `Quest: Name`, optional `DisplayName: Title`,
optional [Start policy](EXECUTION.md#admission), then `QRC:` and `QBN:` in order. Names and ordinary symbols use ASCII letters,
digits, underscore and dot. Keywords for headers and declarations ignore
case. Keys, mappings and command tokens are case-sensitive. Header names do
not assign identity. A mismatch against the shipped mapping is diagnosed.
QRC uses `Message: 1010` or a resolved static name such as
`QuestorOffer: [1000]`. A bracketed ID must agree with the table.
The [scoped macro table](../data/STRUCTURED_TEXT.md#scoped-expansion)
defines both grammars. Empty bodies and empty programs fail.

### Messages and answers

The compiler keeps raw lines and spans. A line containing `<--->` advances
the numeric variant from zero. Empty variants keep their ordinal and emit a
warning. A message without usable text fails. `<ce>` at the beginning of a
line centers it. A separate `<page>` line forces a page break. Do not put a
break before or after an empty page. A native example follows.

```text
Message: 42
<ce>{player:string:plain}, the gate is open.
<page>
Will you help {resource.host:string:plain}?
```

After `QBN:` declare `Person host giver` and optionally `clue 42 host`.
All variants must reference that exact resource. Default `show` requires
presentation through the last page. `ack` requires a successful response.
`activate` is for Say with an explicit activation choice. `once 43` records
successful presentation of a Say for this instance. A Journal or Notice
cannot publish a clue.

Use `operation @quest:prompt@1 55 yes ring no quiet cancel` or
`operation @quest:promptmulti@1 42 east:Watch guard west:Listen listen wait:Wait stay defer`.
The final cancel or defer policy is optional. Omission requires an answer.
Give two to four distinct IDs, each followed by its target legacy task.
A colon introduces a caption of up to 64 characters with underscores for spaces. Omit it
to use the ID's default caption. Reserve ok, activate, cancel and defer.
The imported subset accepts `prompt 55 yes ring no quiet` and numeric
`promptmulti` pairs with classic button IDs 0–5. See the
[complete example](../../tests/fixtures/quest/watch.txt) and
[binary example](../../tests/fixtures/quest/watchbell.txt).
`operation @quest:notice@1 43` posts a passive line through the HUD.
These commands do not offer or start quests.

### Declaration reference

| QBN declaration | Static interpretation |
| --- | --- |
| `variable ready` | Task-visible boolean symbol |
| `Clock due 01:30` | Positive fixed duration in hours and minutes, 5,400,000 game ms here. The same-named task receives expiry |
| `Item gift exact dfu-item-000` or `Item gift gold` | Exact ITEM source key or gold resource, with generation deferred |
| Native `Person host giver` | Bind the exact authorized giver |
| Native `task visit event consume talk` | One clicked condition, consume or observe, talk or grab. The same explicit interaction suffix is available on legacy mode |
| Imported `until done performed:` | Stable monitor identity by authored task position, post-pass test of variable, task or flag |
| `Person host group Questor male` | Occupation group from Quests-Factions, optional male or female |
| `Place site remote graveyard` | Local or remote Quests-Places building, dungeon or exterior class. Permanent sites and faction-specific guild halls await binding |
| `Foe enemy is Zombie` | Quests-Foes key. Actor suitability and world binding remain pending |
| `LiftedCurse prior` or native `global prior packs/classic#global-00` | Read-only link to a checked existing flag. DFU names use Quests-GlobalVars |
| `delivery task:` or native `task delivery legacy` | Ordered commands, preserving original condition positions. Native modes also include event, rising, continuous and deadline |

Ordinary symbols share one scope except matching clock or recurrence tasks.
Forward references are allowed. Imported headless commands form the entry
task. Native uses `task $entry entry`. Both definitions support immediate
and scheduled admission by QUEST. In-task starts schedule independent or linked children.
Automatic cycles and circular waits are unsupported.
An explicit clear represents rearming. [Execution](EXECUTION.md#execution-and-interaction)
defines interleaving, trigger classification and eligibility. See [timed authoring](#timed-authoring) for expiry and endings.

### Command contracts

With a required giver, use `condition @quest:standing@1 0` to compare
the committed issuing faction value against an inclusive signed i32
minimum. Use `condition @quest:reaction@1 -20` after a clicked giver
condition for the current speaker's reaction. Neither command opens a
window or makes a roll. Use the normal Say command for feedback. A bound
person's faction filter accepts an exact stable key or its legacy form.
See [Standing](../../tests/fixtures/quest/standing.txt).

Two read-only native conditions use explicit participating faction keys.
In a rising, continuous or event task, for example, use

```text
variable informed
task response rising
condition @quest:power@1 packs/dfu#faction-201 50
condition @quest:political@1 packs/dfu#faction-201 declaration
operation @quest:set@1 informed
```

Power tests the current inclusive minimum (1–100). The other test records
the first matching event since activation. The subject is the declarer,
victor or faction replacing its ruler for `declaration`, `victory` or
`succession` respectively. No backfill from news. Only the bound session
runtime can subscribe. It indexes (kind, subject) once at activation,
unsubscribes on match and retains just occurrence ID and game time for
subsequent condition reads until quest release or termination. Teardown
drops the index. Controlled reconstruction v7 rebuilds outstanding
subscriptions and refuses forged occurrences. Native SAVE still refuses
quest state. Succession has no automatic effect on a giver or contract.

The same task modes support regional filters with a stable area, kind,
phase and exact subject. Use none except for the mapped persecuted temple
or burning coven. For example, the following rising task needs both a
current persecution and an observed change to ongoing plague.

```text
variable informed
task response rising
condition @quest:regional@1 packs/classic#region-17 persecution active packs/dfu#faction-36
condition @quest:transition@1 packs/classic#region-17 plague ongoing none
operation @quest:set@1 informed
```

Use beginning, ongoing or ending for famine and plague, active for
crime, persecution and burnings, or inactive for absence and return to
inactive. The filter on an end identifies the departing subject.
Resolve against [final policy](../data/FACTION_QUEST_INPUTS.md#regional-policy).
The transition predicate uses the same first-match lifetime, independently
of public visibility, conversations and expiry. No retroactive match.

Native instructions use `condition @quest:when@1 ready and not prior` or
`operation @quest:say@1 1010`. Only operations can carry the explicit
`optional` prefix. This records optional intent for the runner and requires
a fully valid binding. No missing provider or malformed argument is ignored.
Every built-in below is version 1 under provider `@quest`.

| Legacy form | Native local command | Role and ordered arguments |
| --- | --- | --- |
| `setvar x`, `start task x` | set | operation, variable or task |
| `clear x` | clear | operation, variable or task |
| `when x and not y or z` | when | condition, ordered boolean terms with optional negation |
| `say 1010` | say | operation, message reference. Legacy also accepts a static name |
| `start timer t`, `stop timer t` | start-clock, stop-clock | operation, clock |
| `start quest Name` | schedule | operation, mapped quest. Native uses stable path#id |
| `give pc gift` | give | operation, item resource |
| `clicked npc host` | clicked | condition, person |
| `reveal site` | reveal | operation, place |
| `has item dfu-item-000 3` | has-item | condition, exact item ID and positive unit count |
| `has category plate 3` | has-category | condition, ITEM construction policy category and positive unit count |
| `end quest`, `fail quest` | end, fail | operation, no arguments |

Numeric literals are unsigned decimal within signed i32. The exact selector
uses kind `item` in `item-spell.inputs:catalog`. The generic selector uses
a declared category even when no eligible items currently exist. Unit
aggregation, custody and transfer require ITEM. The exact declaration,
quantity conditions and explicit failure are project import extensions.
The grammar is intentionally a supported subset. Unsupported forms such
as implicit route inference, multi-target clear, free-form journal log, recurring
foe creation and unrestricted globals fail explicitly.

The controlled `command_registry.gd.register_plan` accepts only host-selected
provider order, declared dependencies and complete declarations with
`id`, `provider`, positive integer `version`, `role`, ordered `types` and
`legacy` prefixes. Example ID `tools.pack:ring`. The grammar indexes prefix
tokens and arity. Competing matches are ambiguous regardless of registration
order. Native binds exact ID, role and version. Production uses built-ins
only. Packages cannot supply registrations in a quest envelope. Approved
restricted Luau and trusted GDScript activation, compatibility and recovery
remain IMP-050/051 and IMP-038.

### Weather, releases and arranged transport

See the [command and provider inventory](COMMANDS.md) and
[complete stock example](../../content/faction_quest/SkyLedger.txt).
The following are native version 1 forms. Conditions precede operations.

```text
task observe event
condition @quest:enter@1 road
condition @quest:before@1 due
condition @quest:weather@1 road Cloudy
operation @quest:journal@1 1021

task signal event
condition @quest:cast@1 player-learned spell starter-fire-dart
condition @quest:present@1 road
operation @quest:end@1
```

Weather also works in rising and continuous tasks. Use an outdoor
settlement or exterior binding. Match one exact TIME sky per predicate,
`Sunny`, `Cloudy`, `Overcast`, `Fog`, `Rain`, `Snow` or `Thunder`.
A current day and group are required at evaluation. A condition cannot
ask for remote weather or change it. Provide all cases or a fallback.

Cast is a fresh event. Choose `player-learned` or `player-item`, then
`spell` and a single MAGIC ID, or `effects` and one or more distinct
comma-separated effect IDs. Every listed effect must occur on the same
release, in any order. Extra or repeated components are allowed. IDs must
exist in the final MAGIC catalog. Do not combine two event sources in
one task. A ready selection, attempted cast, trap targeting the player,
scripted payload, NPC cast or impact is never this trigger.

```text
operation @quest:prompt@1 1011 yes depart no walk
task depart legacy
operation @quest:transport@1 road due general waive-spell-cost brought walk
```

Define the destination as an exact disclosure settlement with explicit
nonlocal site lists, and the clock as its activation site clock. Reveal
the place in an earlier task. Use a locked Yes branch as the sole trigger
and a dedicated legacy task containing exactly this required operation.
Supply two distinct named legacy operation tasks for success and ordinary
refusal. `general` tries eligible general markers in DATA order.
`general-reverse` reverses that list. Only physical obstruction permits
another candidate. A cleared branch, raw pose, named private marker,
optional command, wider waiver or unbound command is invalid.
Use separate arrival and objective conditions. A refusal can share the
No branch. See [runtime ordering](EXECUTION.md#cross-owner-actions).

### Ordered rewards

Native `QuestFormat: 1` uses `reward-v1` declarations in QBN and
`operation @quest:reward@1 BRANCH`. Each branch has one required call
site in an entry, event, rising, deadline or closing task. Bind a closing
task to one outcome. Put the command before any end command or in the
ending task itself. Use a new branch for a different milestone.

```text
reward-v1 BRANCH ENTRY gold player fixed N
reward-v1 BRANCH ENTRY gold player ranged LOW HIGH
reward-v1 BRANCH ENTRY gold player generated BASE_OR_auto
reward-v1 BRANCH ENTRY standing TARGET DELTA [direct|dfu]
reward-v1 BRANCH ENTRY item player PROFILE COUNT MATERIALS [post]
reward-v1 BRANCH ENTRY pay issuer PRICE coins|tender FEES
```

* Branch and entry keys use package ID syntax. Up to 64 entries per
  branch, unique within it. Use canonical decimal integers. Money uses
  positive gold units up to 2,147,483,647 including fees. Generated base
  and fees allow zero. Ranges include both ends. DELTA is nonzero signed
  32-bit. TARGET is `issuer` (required giver), `person:ROLE` (actual
  bound person's affiliation) or a full faction key. Admission binds
  targets. Each standing row is a separate signed effect, even at a cap.
* PROFILE names a resolved construction template with ordinary ITEM
  collection support. Use one weapon with a comma-separated choice of
  1–32 distinct material IDs, one neutral book or light where supported,
  or 1–1,024 arrows with their compatible material list. Use `-` for
  neutral items without material selection. Multiple arrows require
  eligible stacking. Use separate entries for different individual items.
  Only `post` items wait explicitly for collection after an ending.
* Append `after=ENTRY,ENTRY` for required earlier rows. A conditional
  predecessor must share the dependent's exact condition. A post item
  cannot be a prerequisite. Append `when=PAYMENT:paid`, `:unpaid` or
  `:refused` to a non-payment row. Use all three arms for every payment.
  Omit `when` for independent work. A later declaration alone does not
  require earlier delivery. Only a selected arm executes.
* Membership uses the qualifying initiation contract alone. There is
  no additional membership verb, implicit reputation, LAW fallback,
  execution-time local jurisdiction, bank transfer or mod handler.
  Unsupported required commands invalidate native content. Historical
  inspection has no execution authority. See the [owner table](EXECUTION.md#reward-settlement)
  and [installed example](../mod/README.md#pay-a-guild-job).

### Reference trace

Read-only DFU 1.1.1, `Assets/Scripts/Game/Questing/`. The route is
`QuestListsManager.LoadQuestLists/ParseQuestList/LoadQuest`,
`QuestMachine.ParseQuest`, `Parser.Parse/ParseQRC/ParseQBN` and
`Task.ReadTaskLines`. StartTask aliases setvar, WhenTask constructs an
ordered always-on condition and Say supports numeric or static messages.
StartQuest schedules. Clock accepts more variants than the fixed subset.
Place and Person defer site and occupation selection here. The commented
JuggleAction registration supplies no command. We retain explicit DATA
identities, reject ambiguous and unmatched instructions, never reseed on
parse and never resolve by filename. See the [record of checks](../../../design_docs/development/evidence/IMP-028-1-QUEST-2026-12-24.md).

## Timed authoring

The [opening examples](../../content/faction_quest/Brisienna.txt) add
three native declarations before tasks. `exterior 1010 1025` selects
variant 1 outside and 0 inside from the creation local `variable StartOutside`.
Each listed message must have those two variants. `letter invitation 1020`
joins a readable, reclaimed grant to an existing message. `dialogue lady
invited 1012 1013` projects the named person into information and rumor
topics while the availability variable is true. Reference live controls
with `{key.forward:string:plain}`, a selected settlement with
`{destination.inn:string:plain}`, its building with
`{resource.inn:string:plain}` and the earned date with `{date:string:plain}`.
Use the current action IDs. Keep reference types, controls and variants
intact when translating.

Use `QuestFormat: 1` for the additions below. The import subset retains
fixed `Clock cutoff 01:30`, `start timer cutoff`, `stop timer cutoff`,
`cutoff task:`, `start quest Name`, `end quest` and `fail quest`.
A clock must have a task of the same name. DFU's implicit travel, random
clock, daily and RunQuest strings have no automatic translation here.
Use the following explicit native equivalents.

```text
Clock bell 01:30 activation 1 2 3
Clock wait random 10 20 command
Clock road route 109 159 110 159 2 60 cautious inn foot activation
every check 10 replay 2
task check recurring
operation @quest:set@1 ready
```

* Fixed hours and minutes, inclusive whole-minute range or authored route.
  Route fields are origin x/y, destination x/y, positive integer factor,
  positive minimum minutes, cautious/reckless, inn/camp and
  foot/horse/cart/ship. Optional `host=packs/ph#exterior` after the profile
  names the validated travel policy. This is the default host. TIME's
  resolved rounding and wait apply before multiplication. The larger of
  the minimum and scaled estimate wins. No current equipment, knowledge,
  fare or transport grant participates.
* Omitted start defaults to command. Use `start-clock` to start or resume,
  `stop-clock` to pause and `restart-clock` only after expiry settles.
  Native commands use `operation @quest:start-clock@1 bell` and the
  corresponding IDs above. Use `task bell deadline` for its expiry branch.
  Ordered writes and clock changes at the beginning can affect later due work.
  Put a Say or other deferred work after time-sensitive changes.
* The optional three message keys after start select running, paused and
  expired text. Include `{due}` and `{remaining}` in the first and
  `{remaining}` in the second. Omit all three to hide an internal clock.
  Author the localized message bodies. Numeric dates use year-month-day,
  24-hour time and remaining hours, minutes and seconds rounded up.
* Leading native conditions `before bell` and `expired bell` select
  on-time and late branches. A stopped unfinished clock is still on time.
  `window 480 1020` covers 08:00 through 16:59 at the current destination.
  Endpoints are unequal minute-of-day values, start inclusive and end
  exclusive, wrapping over midnight as necessary.
* `every` takes a positive interval in minutes from activation. Use
  `latest` (default), `skip` or `replay N` with a positive limit. The
  matching recurring task admits only local boolean and story writes.
  Endpoint-changing operations cannot use a destination-only policy.

### End and follow-up commands

* `ending success 6 settle` assigns summary message 6 and a required
  `task settle closing`. Omit the task for no additional closing steps.
  Use `failure` for authored failure. Declaring `abandoned` permits an
  authorized abandonment. Omission protects the quest. Without a summary,
  the title or quest name is retained alongside the status.
  `operation @quest:end@1` and `operation @quest:fail@1` initiate
  finalization. Their suffix is required. Closing tasks can include
  `consume talk` with a clicked condition. `journal 4` earns the
  referenced message. `cleanup item`, `cleanup site` and `cleanup topic`
  require the corresponding owner. Site withdrawal is live. Item and topic
  cleanup still require later providers.
* Declare `story served lantern.pack:served bool false lantern.pack,night.pack lantern.pack`
  once in its originating package. The final two fields are comma-separated
  reader and writer package IDs. Writers must also be readers. Other
  definitions use `use served lantern.pack:served read` or request
  `write` with permission. Cross-package access also needs the manifest
  dependency. Only boolean flags are supported. Read with `when served`,
  write with `write served` or `unset served`. Classic references stay
  read-only. No inferred classic writes or arbitrary script registrations.
* `condition @quest:latest@1 packs/lantern.pack#courier success` explicitly
  selects the last committed instance. Outcome references do not start work.
  `schedule` remains independent. `follow target missing` adds a local
  unavailable branch. `link target continue won lost missing` tracks its
  exact child and sets one branch local on continuation. Use `cancel`
  instead of `continue` to request child abandonment when the parent ends.
  All three branches name variables. Targets are stable path#id strings.
  Fresh clicked events may break independent start cycles. Timed rearming
  can repeat a start in an acyclic graph after a fresh occurrence.

## Places and crossings

In `QuestFormat: 1`, write `Place symbol site` followed by one JSON object
on the same line. See the [complete shop quest](../../tests/fixtures/quest/threshold.txt)
and [pack guide](../mod/README.md#bind-a-destination). [Parsing](place_spec.gd)
checks shape before [winner validation](definition_catalog.gd) resolves fixed
references. Region and location IDs are effective geography keys, including
the resource path before `#`. Layout IDs use the layout domain.

```text
Place town site {"kind":"settlement","tiers":[{"scope":"local"}]}
Place shop site {"kind":"building","tiers":[{"scope":"local","issuer":true}],"entrance":"shop-east"}
Place road site {"kind":"settlement","tiers":[{"scope":"remote","type":2},{"scope":"remote"}],"reveal":"exact","temporary":true}
Clock journey site road 2 5 cautious inn foot activation
cleanup site
```

* Kinds are `settlement` (including contained interiors), `exterior`
  (outdoor footprint), `building` (full interior identity) and `dungeon`.
  A nonempty array of `tiers` runs in order. `local` keeps the issuer's
  settlement. `remote` excludes it in its own region. `wide` excludes it
  across regions. `cross` requires another region. `fixed` requires a
  nonempty `sites` array and has no relative origin rule. Optional `sites`
  and `regions` narrow a tier. Duplicates add no weight. `type` is the
  integral geography classification (0–31), building type (0–255) or
  dungeon type (0–254). Only local buildings can use `issuer:true`.
* Optional `layout`, `placement`, `building`, `interior` and `entrance`
  constrain physical identity. An interior or dungeon may instead define
  `room` as lower-inclusive and upper-exclusive XYZ corners in local layout
  metres. An entrance filters door transitions and cannot qualify a room
  crossing. `exclusive:true` reserves the geographic site.
* Omit `links` for a site-only goal. Each named member in the object is
  scoped to this instance and place. Give its `role` as `person`, `item` or
  `foe`, optional positive integer `capacity` (default one) and a nonempty
  ordered `slots` array. For a shared building interior use
  `"placement":"interior-placement"` to resolve the matched building's
  actual placement. The record and interior building must still agree.
  Use a placement and record for a quest marker
  (199/11 person or foe, 199/18 item). Only an exclusive foe slot can
  request `replace:true` on a fixed or random enemy record. A `point`
  requires a bounded room and a finite in-bounds XYZ triple. See the
  [shared marker](../../tests/fixtures/quest/gate.txt) and
  [replacement and markerless examples](../../tests/fixtures/quest/member.txt).
  These declarations reserve logical requirements. No actor or item is
  created. Replacement needs a bound occupancy participant before admission.
* Use `condition @quest:present@1 shop` in a rising or continuous task or
  as a filter in an event task. An event admits one source, e.g.
  `condition @quest:enter@1 shop` or `condition @quest:exit@1 town`.
  The three `-type` variants take kind and number instead of a symbol,
  e.g. `condition @quest:enter-type@1 dungeon 0`.
* `operation @quest:reveal@1 road` requires a disclosure policy. Pair
  `text` with an authored Say or Journal hint. `partial` grants regional
  knowledge, `exact` the map mark. Omission or `none` denies reveal.
  Temporary partial or exact contributions require `cleanup site`.
  A site clock substitutes the place symbol for the four route coordinates
  and uses the same remaining fields and matching deadline task.

For imports the verified table classes 0, 1 and 2 select building, dungeon
and exterior. Guild or faction-dependent selectors remain unavailable.
DFU local dungeon redirects to remote. A typed dungeon has an explicit
second tier of any remote dungeon. No implicit house broadening in the
native grammar. A leading legacy `when pc enters hamlet` or corresponding
`exits` uses a verified exterior table type. Simple `reveal symbol` means
exact. Free-form names, permanent-site codes, optional map notes and
unmapped triggers remain unsupported. Use fixed stable IDs for authored
equivalents. No script provider registration changes.

## Bound resources

Use `QuestFormat: 1`. A Place link reserves space. Only a matching explicit
`bound` declaration creates or connects a resource. Symbols are scoped to one
quest instance. Each physical member needs its own place/member pair. An
unbound Place link remains legal and inert. No stock text is guessed into
an executable binding.

| Form | Meaning and validation |
| --- | --- |
| `Person sender giver` | The issuer captured on the start request. A giverless start cannot bind this person. |
| `Person clerk bound {"slot":"packs/inn.staff#clerk"}` | The original actor of this published placement. The slot needs a known assignment. |
| `Person witness bound {"faction":510}` | One eligible present person in the active room, sorted by stable ID before selection. The instance retains the choice. |
| `Person guide bound {"place":"keep","member":"guide","name":"Thessa","art":[184,17]}` | Generate one NPC with a classic flat. Require a person link. `move-person@1 guide 2` uses the second declared slot. |
| `Foe defender bound {"place":"keep","member":"guard","archetype":"dungeon-skeleton","visibility":"visible","ending":"remain"}` | One required member. Repeat under a distinct symbol and link for each sibling. The visible policy allows arrival in view. Replacement slots also require `"original":"retire"`. |
| `Item letter bound {"source":"grant","profile":"book-0","quantity":1,"use":"read","ending":"reclaim"}` | A linked readable. `give@1 letter` is an explicit acquisition. Use `existing` to require exactly one matching ordinary carried book at activation, or `marker` with `place` and `member` for a placed pickup. |
| `Item books bound {"match":"exact","key":"dfu-item-277","quantity":3,"partial":true}` | Ordinary units with a stable item definition. Use `category` with `weapon`, `neutral` or a published construction category for a category objective. Set `partial` false for an all-or-nothing hand-in. |

Use the fully qualified identifiers in the fixtures. For example,
`condition @quest:clicked@1 recipient` selects exactly the bound actor.
Declare `task handover event consume talk` and put
`operation @quest:deliver@1 books recipient` first after the conditions.
The role must agree with the click. With `partial` enabled, a large stack
also offers a single unit. Choose the proposed amount or a single unit and
use Give to submit a subset before finishing the objective.
[Arsenal](../../tests/fixtures/quest/arsenal.txt) shows an all-or-nothing
category request across different weapons. Delivery surrenders the reviewed units
to the named recipient. Further operations wait for the full objective.
`condition @quest:carrying@1 books` is read-only. Ordinary `has-item` and
`has-category` checks continue to include equipped units. Neither command
authorizes removing equipment.

A placed slot may also declare `successor`, `original` (`away` or `hidden`),
`service` (Boolean) and `ending` (`restore`) together. The winning slot
must name this successor and separately authorize service. This requires
a live free original, one substitution per start and no simultaneous
existing or marker item acquisition. See [Deputy](../../tests/fixtures/quest/deputy.txt).
Use `@quest:hide@1`, `@quest:show@1`, `@quest:mute@1` or
`@quest:unmute@1` on a person. They change just the invoking role's
contribution. Other claims and room conditions still apply.

For physical links and substitutions put `cleanup members` first.
For linked items declare `cleanup item`. A marker requires `reclaim`.
An acquired item can instead specify `permanent`, which clears the link
in place. `use` is `block`, `read` (continue into the reader), or
`intercept` (consume the Use action and require an authored use event).
An event task can watch a single linked role with
`condition @quest:used@1 letter`, `condition @quest:recovered@1 letter`
or `condition @quest:dropped@1 letter`. The last requires
`"drop":"outdoor"` and a committed ground placement. Unspecified movement
permissions stay closed. Broken links cannot authorize another grant.

While an exact carried link is live, `operation @quest:permanent@1 copy`
converts that object in place. An explicit `operation @quest:forfeit@1 copy`
requires `"loss":"replace"`, `"loss":"redirect"` or `"loss":"fail"`.
It surrenders that exact carried object. Replacement creates a new identity
in the same transaction. For redirect, script the next steps in the suffix.
Failure starts the failure ending. Missing instances, detached markers and
unreadable custody cannot authorize a surrender. See
[Exchange](../../tests/fixtures/quest/exchange.txt).

See [Tower](../../tests/fixtures/quest/tower.txt),
[Dispatch](../../tests/fixtures/quest/dispatch.txt) and
[Library](../../tests/fixtures/quest/library.txt). Native bound roles have
no automatic legacy import. Existing verified imports keep their previous
inspection and execution limits. Unsupported profiles, destinations and
providers stay closed. A published definition is never an automatic start.

### Bound death rules

The [Castle example](../../tests/fixtures/quest/remains.txt) adds these
optional fields to a bound foe. Each role names exactly one actor.

```json
{
  "injured": "wounded",
  "objective": {
    "members": ["defender", "sentinel"],
    "target": 1,
    "credit": "player",
    "after": "arrived",
    "killed": "fell",
    "alternative": "missed"
  }
}
```

Declare a shared objective once on one included member. No actor can
occupy two positions or participate in multiple groups. Choose a positive
integer up to the number of members. Use `any` for any confirmed death.
Omit `after` to count from binding. Otherwise the first true assignment to
that local variable starts eligibility. Clearing it later does not reverse
the milestone. Each optional per-actor `injured` variable is set at first
actual health loss. Keep this variable distinct from the group's milestone
and reactions. QUEST sets the shared `killed` variable when the count
reaches the target and `alternative` on an ineligible death. Use
`condition @quest:when@1 missed` and `operation @quest:fail@1` in a
rising task if that should fail the quest. A condition added later can
read the same facts. The engine gives no automatic reward or ending.

A bound readable item with `"source":"corpse","foe":"defender"` is a
required original drop. Use `"source":"grant","foe":"defender"` with one
`operation @quest:give@1 note` for a later grant. Every grant needs its
own item symbol. Use single neutral books with explicit use and permanent
or reclaim ending, just like carried links. Keep `cleanup members` before
`cleanup item`. A missing or unready body rejects a later action into
recovery. Script its trigger after the relevant death. Detached settled
custody can receive the unit, with access deferred until reattachment.
No arbitrary death callback, loot redirection or loss substitution is
available. Existing one-member declarations require no edits.
