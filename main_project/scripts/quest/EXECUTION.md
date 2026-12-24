# QUEST runtime · IMP-028 Increments 2 and 3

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
cursor rejects obsolete delivery. Script starts schedule independent or linked children with internal delivery. A scoped observer registered via `observe` reads the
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
  Story declarations have their own access checks.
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
message, grant or rising edge is replayed. Outstanding modal choices and
unacknowledged final deliveries are outside this projection. It is not a
native SAVE participant.

Native capture rejects unsettled QUEST state before capture work. No
long-lived gate is acquired. After outstanding work releases, the ordinary
boundary is available again if no unsupported character facts remain. One-time history is an
actual character fact that survives instance release. Native capture of a
character carrying that fact remains unsupported for that session pending
IMP-038. Never clear history to make a save succeed. Ordinary quest-free
saves and `base/dungeon-flags` keep their schema and restoration path.
See [committed time and outcomes](#committed-time-and-outcomes) below.
Recovery episodes and notices remain Increment 4. Logical generation,
offers, rewards and faction qualification await IMP-029 through IMP-032.

## Committed time and outcomes

See [timed authoring](DEFINITIONS.md#timed-authoring). CORE gives the
production runner its session schedule, a rest guard and access to the
session's quest stream. Character and ticket attachment stays lazy.
[The clock index](clock_book.gd) orders current rows by due time, instance
and symbol. It removes superseded entries synchronously. TIME alone writes
the timestamp and fraction. The [timed dispatcher](../magic/timed_calendar.gd)
orders existing effects before QUEST at a tie. It retains the assigned
packet and answer only through TIME release. The regular no-due fast path
reads the two index heads. There is no calendar signal listener in QUEST.

Expiry marks the run, closes the on-time route and wakes its paired task.
Local and story writes and schedule changes at the head can settle
synchronously. Task traversal, prompts, owner calls and terminal delivery
resume in the ordinary eligible pass. A covered activity can finish without
waiting for a UI decision. The admitted subset has no blocking mid-trip
choice. The exact deadline remains a committed fact while the UI is covered.
A claim must still qualify at task intake. A rejected delivery rechecks
conditions. An uncertain one must reconcile before considering a retry.

Rest and travel process destination-only recurrence across their whole
activity. Each settlement call handles one selected occurrence or one
skipped range, even when the requested journey ends early. The owner
retains only its next occurrence and any current replay allowance. The
ordinary and controlled single-request paths use the TIME endpoint.
Paused menus do not tick the runner. The Journal shortcut shows the current
detached deadline projection and retained summaries in the same information
box used by Say. No continuous HUD or alternative wall clock runs.

A closing request keeps the operation, intended status, required suffix,
outstanding declared steps and any remaining imported delay. Ordinary
objectives cannot claim while closing. The last required step releases its
owner receipts. The terminal boundary publishes a stable per-character
instance result, detaches placed reservations, removes timers and retires
the active instance. The optional observer receives `quest_ended` after
commit. The owner retains the summary, message, journal IDs, giver, faction,
times, definition and signature. `outcome(id)` reads one instance and
`latest(definition)` selects by commit order. Keep one-time history and
story values for the character. Keep an outstanding cleanup cursor until
every named consumer confirms. No one-week deletion.

Links hold the start order and operation until admission, then the exact
child ID and owed result. Continue releases a parent wait. Cancellation
requests the child's authorized abandonment. Refusal suspends the parent.
Failed activation can be retried as an activation. A faulted child remains
a child with outstanding work. Parent continuation consumes the result once.
A scheduled independent start does not depend on the parent remaining alive.

Controlled reconstruction checks the saved committed timestamp, character,
content signatures, plain data, schedule bounds, link direction, child
outcome and owed receipts before rebuilding the derived indexes. Projection
coherence detects accidental edits. This is trusted in-process evidence,
not a durable codec or hostile-input authentication boundary. The existing
capture coordinator refuses active QUEST work and unsupported history,
including outcomes and story flags after teardown. No migration. Native
`base/dungeon-flags` remains separate. The placed reservation is live.
ITEM custody, site links, dialogue follow-ups and rewards are controlled
or unavailable until their real providers are delivered.
