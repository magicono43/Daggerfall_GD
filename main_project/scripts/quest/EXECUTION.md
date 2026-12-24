# QUEST runtime · IMP-028 Increment 2

[Static definitions](DEFINITIONS.md) stay detached and inspection-only. CORE
constructs [one executor](runtime.gd) and its [domain calls](execution_ports.gd)
for ordinary sessions. The shell supplies presentation. CORE retirement
releases the observer, actors, task state, requests, ticket and all derived
indexes. The session provider is the admission authority. A data pack has no
start capability. New, load and setup never infer a start from a list or a
filename. Opening registration belongs to IMP-036.

## Admission

Use `core.quests.capability(core.provider, session, id)` for the runtime
handler check against the current registry and committed ticket. It checks
the reachable schedule chain, provider, version, command and resource
support. Even optional commands need complete valid declarations and
operands. No lookup of a method by authored name occurs. A positive result
still requires the actual request and live context. Unsupported stock stays
available through inspection. Unsupported owners reject the entire plan
before executing its prefix.

The trusted provider submits a plain dictionary to
`core.quests.start(core.provider, request)`. [The short route](../../tests/quest_play_cases.gd)
uses exactly this operation.

| Field | Meaning |
| --- | --- |
| session, character | Current CORE session and SAVE character identity |
| sequence | Next positive requester sequence for this scope, starting at 1 |
| origin, definition | Requesting operation and stable path#key |
| giver, faction | Explicit placed actor and integer faction, including 0 for factionless actors |
| mode, wait | immediate or scheduled, plus an explicit boolean authorizing the declared wait |
| after | Earlier pending order or 0. A failed dependency blocks activation |
| offer, prerequisites | Original dictionary and array. Live admission requires empty values until offer and eligibility owners bind |

Pre-admission refusal leaves the sequence available. A queued, waiting,
committed or failed result carries its order. Repeat the identical request
to collect the current outcome. Call `acknowledge(owner, session, sequence)`
after consuming a final result. This removes the delivery slot. The scalar
cursor rejects obsolete delivery. Scripts only schedule children and owe no
external receipt. A scoped observer registered via `observe` reads the
committed instance, history and bindings in `quest_started(event)`. Return
false to diagnose delivery failure. No second notification or rollback.

The optional header `Start: required deferred repeat` also applies to imports.
The three fields are giver policy (`required` or `giverless`), attachment
(`loaded`, `deferred` or `wait`) and history (`once` or `repeat`). Omission
requires a loaded giver. In the absence of an explicit header, resolved
list flags starting with 1 select one-time history, matching the pinned
QuestListsManager. Unlisted definitions default to repeatable. Conflicting
rows or header fail validation. Giverless permits an empty giver with faction
zero. A named giver resource still requires a real binding. Deferred uses
an existing known NPC identity even outside the room. Wait requires the
same actor and faction when the room is available. Missing actors, invalid
context and lost eligibility fail. A different last click is irrelevant.

## Execution and interaction

The end of the ordinary settled physics interval in SessionShell supplies
CORE's actual eligible nanoseconds and interval identity. Duplicate packets
are ignored. The period is 100,000,000 ns, with fractional carry and at most
one update per packet. Whole excess periods do not cause catch-up. Rest,
travel, failed or interrupted settlement, startup, crossing, retirement,
capture, pause and modal input supply no additional ticks. No render timer,
world-time jump or synthetic deadline progression is involved. With no
pending starts, awake instances or measurement there is no clock work.

At tick entry freeze pending orders. Ready independent work can pass an
explicit wait. Starts from callbacks, drain and tasks enter the next batch.
Scheduled starts can run in the same tick as admission. A safe external
immediate start publishes now and first runs on an eligible tick.
Activation serial orders instances, including reawakened instances.
Resource update precedes [task traversal](task_pass.gd). Local and global
reads occur at the authored command. An immediate message breaks the pass,
and the next eligible pass resumes its suffix before the next task.

* Legacy `when`, `has item` and `has category` are always-on conditions.
  The first evaluated result sets or clears. Later true results set, later
  false results leave state alone. Separate lines do not mean AND. One
  `when` uses DFU's left-to-right joins, negation and successful AND before
  OR short circuit. A click is an ordinary inactive-task trigger.
  `until name performed:` creates an initially active monitor. It checks
  after the action pass, then stops or rearms. Self-clear rearms at the
  task boundary so the authored suffix runs once.
* Native rising and continuous modes use a conjunction of leading conditions.
  The initial edge baseline is false. Sustained truth cannot rerun completed
  operations. Event mode requires a fresh confirmed click and leading
  predicates. Use `Person host giver`, `task visit event consume talk`
  and `condition @quest:clicked@1 host`. Explicit roles are consume or
  observe, actions talk or grab. The compatible clicked default is consume
  talk. Event sources without a runtime binding remain unavailable.
* ITEM reads indexed current player inventory, including equipped units
  still carried. It excludes expired, quest-protected and bound records.
  Compare stable item-spell input record or construction category and sum
  whole units. No reservation, transfer, consumption or random draw.
  Global reads use the existing 64-bit mapping in [dungeon flags](dungeon_flags.gd).
  No additional writer.
* NPC holds a single aggregate reservation per actor/action. QUEST indexes
  matching instances and uses the first eligible consumer within each one.
  Explicit observers receive the same confirmed event once. Competing
  consumers show the classic picker. The preliminary observation has no
  effects. Cancel dispatches nothing. Selection rechecks MOVE's ray after
  the popup closes, actor, access, room, incarnation, sequence, action,
  eligibility and candidate set. A claim remains until its task settles.
  Dropping or releasing removes the last corresponding reservation.
* Say uses literal decimal-keyed lines, split after 23 lines per DFU's
  increment-before-comparison rule. Long wrapped text scrolls. Mouse click,
  Enter release and Escape advance or dismiss. Titles come from DisplayName
  or the quest name. Identical titles add instance numbers. Arrow tooltips
  use localized quick-use keys. Authored translations replace the data
  winner. Full message expansion remains QUEST-007.

## Recovery and lifetime

The action key combines instance, task, run and zero-based command ordinal.
The owner's call carries session scope separately. Explicit precommit
rejection permits retry of that step. Unknown commitment requires a lookup
of that same operation before proceeding. A committed owner receipt stays
only through outstanding suffix work. The boundary releases receipts and
claims. A new run can use the same authored action with a different key.
A fault suspends the instance. Only the trusted provider may retry its
current operation. No global deduplication history. `release` is an owner
lifetime handoff for a settled instance. It does not decide quest outcomes.

[Controlled reconstruction](reconstruction.gd) snapshots current locals,
task flags, edge baseline, run, completion positions, claims, outstanding
receipts, instance counters, waits, order and one-time history. A clean
owner rechecks the character, definition/model and command signatures,
logical references and outstanding owner results before publication. The
same live owner may reconstruct an unchanged projection. Pending requests
rebind to the new session and revalidate at activation. No activation,
message, grant or rising edge is replayed. Outstanding modal choices,
unacknowledged final deliveries and terminal workflows are outside this
projection. It is not a native SAVE participant.

Native capture rejects unsettled QUEST state before capture work. No
long-lived gate is acquired. After delivery and release of all repeatable
work the ordinary boundary is available again. One-time history is an
actual character fact that survives instance release. Native capture of a
character carrying that fact remains unsupported for that session pending
IMP-038. Never clear history to make a save succeed. Ordinary quest-free
saves and `base/dungeon-flags` keep their schema and restoration path.
Exact expiry, closing outcomes and story globals remain Increment 3.
Recovery episodes and notices remain Increment 4. Logical generation,
offers, rewards and faction qualification await IMP-029 through IMP-032.
