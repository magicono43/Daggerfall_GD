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
  An explicit new reference cannot use this exception. The only currently
  validated stock script is `packs/dfu#quest-001`. Neither list is an
  opening requirement or an offer authorization.
* All reads report `runtime_available=false`. Generation must bind concrete
  entities, sites and inventory later. A valid selector with no match is a
  generation failure. See [runtime admission](EXECUTION.md#admission) for the
  separate capability result. Publication runs no gameplay effects.
  The existing dungeon flag owner retains its 64 booleans per character.
  Read references do not give scripts permission to write them.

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
Message macros remain literal for QUEST-007. No implicit translation of
mechanics occurs. Empty bodies and empty programs fail.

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
  require the corresponding owner. These providers are controlled only.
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
