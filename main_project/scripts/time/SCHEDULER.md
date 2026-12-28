# Chronological due work — IMP-014 increment 2

**2026-12-28 · [Weather and daylight](ENVIRONMENT.md).** TIME owns the
earliest exclusive interval end. It also considers the next local marker
while a schedule observer is connected. The ordinary fast path may pass
only before the next required instant. The scheduler caps range work at
that instant. An earlier split uses one existing work unit. On a tie,
clock and current weather are committed before notification and due-owner
delivery. An interrupted advance leaves future boundaries unconsumed.
Fast Travel supplies the current route leg and a midnight slice limit.
While travelling, renew interval groups but defer the visual destination
and lazy daily draw to placement. Clock queries and AV never advance a
weather source. The derived deadline is rebuilt from the current spans.

**2026-12-24 · [IMP-028 clocks](../quest/EXECUTION.md#committed-time-and-outcomes).**
The production declaration remains the single built-in `magic-timed` service.
CORE also binds QUEST to the same session before the first lazy admission.
The qualified dispatcher reads the indexed QUEST deadline and recurrence
heads even when it has no other timed work. Coincident existing work,
including career and outdoor expiry, precedes QUEST. The dispatcher
rechecks the current head, session and revision at intake. It retains only
the exact assigned response until TIME accepts it. A missing response after
entry to mutation cannot authorize another application. Stale plans are
rejected. A release failure leaves the route and settlement hold intact.

Exact clock expiry is chronological. A single request selects passive
recurrence at the actual endpoint. [Segmented activities](ACTIVITY_POLICIES.md)
own their final handoff. Ordinary input, movement and fractional accounting
still use the existing continuation path. The native save exception for
settled production work excludes any unsupported QUEST facts. Earlier
descriptions below record the controlled scheduler at its original delivery.

**2026-12-21.** [Exterior player drops](../item/outdoor_drops.gd)
use the same qualified [timed provider](../magic/timed_calendar.gd).
A read of the heap head gives the next actionable deadline. Break ties
after spells, conditions, souls and temporary objects, then by lexical
pile ID. Each current occurrence processes one pile. Refresh or removal
advances the revision. A protected remainder leaves the index until
a real deposit or release. MOVE wakes deferred cleanup on delivery.
Use the existing exact outcome, release and recovery protocol in both
ordinary and accelerated time. Never delete on the committed signal.

**PH-16 R1 interface/lifetime update, 2026-12-08:** Providers now implement checked
`calendar_release_due(original_packet) -> {ok:true}` after assigned exact/range
work is accepted. Failed release holds settlement and supports explicit retry;
never discard its mutation receipt first. One current cursor per owner and the
last consumer pass replace cumulative occurrence/pass histories. Requester
release clears completed pass delivery. `recover(caller, ticket)` can re-read a
pure failed plan from current settled cursors without replaying mutations.
The [rest contract](../../../design_docs/development/REST_ACTIVITY_CONTRACT.md)
supersedes older session-long retention descriptions below. Existing controlled
providers without this new release interface need adaptation when requalified;
their historical reports are not current passes. No broad scheduler matrix or
active scheduler SAVE qualification is claimed here.

The [increment-3 range policy extension](ACTIVITY_POLICIES.md) qualifies explicit
controlled activity policies alongside this accepted chronological fallback.
Statements below excluding bulk/holidays describe increment 2's delivered scope.

`calendar_clock.gd` remains the sole timestamp/fraction writer. Its `due_work.gd`
helper retains one in-memory operation through bounded passes. CORE owns all
gates. Owners retain domain mutations, indexed timing and assigned outcomes.
This is controlled scheduler qualification, not real QUEST/MAGIC/rest/travel/
prison policies, equivalent bulk activity processing, holidays or native SAVE.

## Admission and lifetime

The existing bound CORE ordinary source and authorized calendar activities are
the only requesters. `SessionLifecycle.advance_calendar_request(actual_owner,
request)` exposes the activity path. The five-field increment-1 duration request
remains supported. A seven-field request adds `start` and `endpoint`; both must
be nonnegative native int64 values, endpoint must exceed start, their difference
must equal duration, and a new request's start must equal the current timestamp.
Runtime bools/floats do not qualify as integers. Activity authorization still
uses the actual current session provider, monitored callback and captured intent.

Admission retains session, actual requester, immutable request identity/reason,
original start, requested target/duration, calculated final fraction and current
committed endpoint. Competing requests return busy; none is queued. Repeated
requests return retained progress/results. Changed intent under an identity
rejects. Each continuation ticket is exactly `{session,operation,pass}` with
integer identities. The actual initiating owner or bound CORE ordinary producer
may continue it. Duplicate passes return their original result, including after
completion. Retirement clears operations, receipts, declarations and callbacks;
old tickets cannot affect a replacement session. The DATA Object identity and
constant-cost publication ticket are pinned with the session policy.

Normal ordinary retries retain their six packed int64 facts. Scheduler ordinary
terminals add eight packed numeric metadata facts to reconstruct the richer
outcome, rather than deep per-frame request/result Dictionary histories. Actual
multi-pass operations retain pass receipts for current-session duplicate-delivery
guarantees. No durable receipt compaction or long-session SAVE promise is made.

## Owner declarations and checked calls

A ready session service with `calendar_due_work:true` supplies an actual provider
and exactly `calendar_schedule:{id,version,after,interacts}`. IDs use the existing
stable handle validator; version is a positive int64; dependency/interaction
arrays contain unique other declared IDs. A string alone has no authority.
Bindings are fixed at CORE's initializing boundary. Missing bindings, cycles and
interacting owners without transitive declared precedence reject activation.
The validated topological order uses lexical owner IDs for independent ties.
Transitive precedence is cached once for that declaration revision. There is no
live declaration replacement; change requires a new session composition.

Providers implement:

* `calendar_schedule_current(session,version)->bool`: pure exact-scope and
  declaration freshness check.
* `calendar_next_due(packet)->Dictionary`: pure indexed next lookup. Packet
  contains session/operation, original start, requested endpoint, committed
  endpoint, reason, interruption flag and that owner's acknowledged cursor.
  Return `{kind:"none"}` or exactly
  `{kind:"due",timestamp,occurrence,revision}`. Occurrence is a nonempty bounded
  stable string, revision a nonnegative integer. Return the earliest applicable
  instant strictly after original start and at or before requested endpoint,
  never before the committed endpoint or already acknowledged cursor. Owner
  indexes handle cancellation/new rules and must not charge pre-creation time.
* `calendar_due_current(packet)->{kind:"current",revision}`: pure occurrence
  freshness check before committing its timestamp. Dispatch includes owner,
  stable occurrence, due timestamp and expected revision.
* `calendar_apply_due(packet)`: validates the expected scope/operation/occurrence/
  revision again at mutation intake, retains its assigned result and returns
  `{kind:"completed"|"interrupted",session,operation,owner,timestamp,occurrence,revision}`.
  TIME checks every echoed receipt identity and numeric type. Owners own changes and
  any RNG. An invalid/failed/ambiguous result is never assumed non-mutating.
* `calendar_due_outcome(original_dispatch)`: recovery-only pure reconciliation
  lookup. Return the exact retained completed/interrupted outcome, or matching
  `{kind:"not-applied",session,operation,owner,timestamp,occurrence,revision,retry_authorized:true}` only after
  establishing that retry cannot duplicate a mutation. Unknown remains failed.

Callbacks use the existing scoped engine-error monitor, strict result checks
and detached packets. Silent within-domain errors that a release VM does not
report cannot be detected by this mechanism; the existing RULE limitations
remain. Diagnostics never invoke a mutator to inspect its result.

## Chronology, budgets and recovery

IMP-032 keeps one continuous registration. Its earliest-deadline calculation
compares the existing minimum and QUEST plan against FACT's scalar next
deadline. Take the minimum of membership expiry, recruitment, 112-day
normalization, NPC political news expiry, weekly power, 38-day diplomacy and any bound daily market.
No deadline requires scanning factions on idle frames.
The ordinary direct-commit shortcut uses this same
decision. At equal instants preserve the prior source order, then QUEST,
then FACT. Within FACT use membership, recruitment and normalization,
then news expiry, power, diplomacy with conditions and the optional
[market step](#regional-exchange). Political updates use the
[validated sequence](../data/FACTION_QUEST_INPUTS.md#political-inputs).
Each due head carries its own phase, exact timestamp, definition ticket,
graph revision, standing boundary and government revision. Replan after
each release. A power or diplomacy release can yield a remaining tail
as pending-budget. The same TIME hold covers continuation and a lost
release reply. Only the exact pending release can acknowledge an already
cleared FACT dispatch. TIME commits the instant first. The facade holds just the
assigned result through reconciliation and release. A later failure cannot
reapply standing. Interruption discards future deadlines in the abandoned
tail. Starting exactly on a processed multiple does no further work.

A sentence needs a session LAW service bound to activity `sentence`, its
current request and reason `sentence`. Only that provider can consume the
interval with normalization suppressed. The distinct four-hour release
interval dispatches normally. [Standing](../fact/STANDING.md) owns the
values and cursor. The LAW provider remains a controlled integration.

The default processing budget is **64 work units per pass**, configurable to a
positive integer up to 1,000,000; the fixture uses one. One unit performs either
one owner next-index query, one selected dispatch (bounded owner selection,
freshness check, at most one mutator/ack), one reconciliation lookup, or final
endpoint handoff. Every unit is bounded by the fixed declaration count and the
owner's bounded indexed-call contract. Wall time and gameplay RNG do not order
or count work. Only one next projection per owner is retained, never all hours
or occurrences to a distant target. Pure structural next/count/filter queries
are O(1) in interval length in `calendar_crossings.gd`.

Scan the declared providers, choose earliest due time and stable dependency
order, then commit at most to that instant. After each mutation, discard stale
future projections and re-query owner indexes. No segment passes an unsettled
consequence. A newly returned same-instant predecessor of an already settled
dependent fails explicitly. Binding/dependency versions cannot change in flight.
Same-owner coincident occurrences are selected by its stable indexed cursor.
Already committed obligations use the retained original start/cursor, preserving
start-exclusive/end-inclusive semantics without losing unfinished work at start.

An interruption stops further chronology, re-plans with `interrupted:true` for
owner-approved post-interruption eligibility, and settles still-applicable work
at that instant. It returns actual = committed endpoint minus original start,
with no future occurrence applied. No real lethal/death owner is qualified here.

Before mutation, TIME records an uncertain dispatch. On failure it retains
earlier time/effects and the exact uncertain identity. Stock frames stop; explicit
`continue_pending(actual_owner,current_ticket)` invokes reconciliation before
any possible retry. Unknown outcomes keep the hold and failure. A matching
retained outcome acknowledges without invoking the mutator again. A checked
non-commit outcome permits one retry. Planning/declaration corruption that has
no mutation reconciliation path requires session replacement; it is not skipped
or silently repaired by a new provider.

## Fraction/backlog accounting and gates

CORE applies its intended rate and nanosecond quantization once before admission.
TIME applies calendar rate once, retaining original eligible ns and the exact
target/final fraction. Continuation never scales/re-admits that elapsed input.
Held frames contribute zero fresh duration; the final continuation frame also
contributes no physical delta. No wall-clock catch-up is introduced.

An ordinary chronological whole-ms boundary consumes the earlier fraction and
sets committed fraction to zero; the calculated final fraction stays in the
retained tail until completion. On failure/budget/pause the uncommitted tail is
retained. On interruption, `remaining_ms` and `target_fraction` explicitly report
the discarded tail; it is not silently requeued. An interruption before any
whole-time commitment leaves the initial fraction unchanged. Explicit durations
preserve ordinary fraction at every segment and ignore calendar rate. A
fraction-only ordinary update has no crossing or fabricated time transition.

TIME acquires the exact-session `time:settlement` hold on simulation/input/save
before processing. Continuation excludes only that hold and the initiating
activity's own exact-session reserved hold for new chronology. Pause/focus/load/
safety blockers still prevent a later timestamp. Already committed obligations
may finish while independently paused. Only a settled completed/interrupted
handoff releases TIME's hold. Budget/failure never transiently enables play.
Application-scoped same-named holds remain independent. Legacy two-argument
`SessionGates.blocked_except` behavior is unchanged.

The actual stock shell continues admitted work before checking ordinary
simulation eligibility. Pending/interrupted outcomes stop physical work without
fatal recovery. Genuine scheduler failures expose the retained reason and await
explicit reconciliation under TIME's hold; no automatic mutation replay occurs.
During a cancellable CORE preflight/session operation, the source waits without
calling the continuation or adding elapsed input. Cancellation resumes the
retained operation; replacement retires it. Busy CORE eligibility is not a fatal
calendar failure, and does not invalidate the outgoing session on cancellation.
Frame and retry handlers capture their original scope, so an owner-triggered
replacement cannot apply the old result/recovery message or physical delta to
the replacement session.
Ordinary no-scheduler failures retain the existing CORE required-service recovery.
For enabled scheduler profiles, accounting precedes consequential input and
physical gameplay never receives a partially reconciled frame. A composition
declaring real MOVE activity is rejected until the native TIME/MOVE/CHAR interval
bridge is qualified. The accepted controlled MOVE/CHAR microsecond providers,
movement/AV rates and independent slow cadence are unchanged.

## Queries, notification and restore boundary

Structural queries validate endpoints/filters, exclude start/include end and
return grouped coincident records once. A year rollover carries new hour,
midnight, new day/month/year. Named daylight/city-light context remains with
owners; no DFU reference lighting policy is installed. Queries mutate no time,
remainder, gate, owner or RNG.

Committed notifications contain actual chronological segments and `settled:false`
for scheduler progress. Query `settled` is false throughout an active operation.
The segment notification's operation is the session-unique scheduler serial as
a string; final request outcomes retain the caller's operation name and expose
that scheduler serial as integer `continuation.operation`. Correlate under the
session, rather than assuming caller operation names are unique across owners.
One read-only `settled` notification reports the terminal handoff; observer
failure/replacement cannot dispatch required work. Presentation uses committed
numeric context and must not advertise pending progress as ready world state.

The accepted seven-field `calendar-clock-state-v1` remains unchanged for the
no-required-work profile, including compatible start/rate overrides and zero-time
restore. All enabled scheduler profiles reject capture, and reject clock-only
restore during binding: no coherent owner-state capture/restore contract exists
yet. Clearing the old due-work boolean cannot qualify an in-progress snapshot.
No generic in-flight save reconstruction is provided.

## Verification

The accepted `calendar_inventory.json` is unchanged. The versioned additive
`scheduler_inventory.json` is required by DEV-014 and both Windows exports.
Controlled entry/owners are labelled. Review uses `tools/review_scheduler.ps1`;
automated smoke remains separate from human acceptance. Parent IMP-014, M2,
increment 3, real owners, physical interval integration and full SAVE remain open.

## Regional exchange

FACT completes conditions inside diplomacy. One optional ECON head
follows all political work, via the same qualified TIME participant.
The validated order is diplomacy, conditions, market. Weekly drift
runs only on its own multiples. Budgets, interruption and the ordinary
shortcut consult the same minimum. No market means no extra deadline.

CORE installs [regional-prices-v1](../econ/market.gd) before fresh entry and
restore. Controlled tests can substitute a session participant script. [ECON](../econ/regional_exchange.gd) constructs it per session.
It declares a stable POLICY string. On new entry initial(scope, now,
ids) returns complete keyed multipliers. Restore instead validates the
saved policy, exact day, coverage and values, then derives bands. Low
is below 500 and High above 2000. Both equalities are Normal.

One immutable input per region carries session, at (boundary ms), policy,
political signature/revision, merchant and province IDs and powers,
stable area key, previous multiplier and ordered index. ECON stages
one day and up to 16 assignments per TIME dispatch. assign(request)
must return the exact request, kind assigned and integer value 250–4000.
On ambiguity outcome(request) must establish that assignment or an
explicit unassigned result before retry. release(request) acknowledges
with the request and kind released. Reconcile lost release replies
through released(request), returning released or held for that request.
The participant can use ECON's current pending cursor to reconcile.
Discard delivery state on acknowledgment, never keep dedup histories.
Only the final release publishes the complete day. Keep the previous
publication visible but unready during catch-up. No dependent politics
or capture during failure. The settled publication is ECON's portion
of the government envelope. Each slice acquires the economy source under
the exact FACT due authorization and releases its reference on return.
Initial draws require the covered New Game operation. A missing mapping
never implies neutral pricing. The locked [price parameters](../mod/README.md#configure-quotes)
replace the default bounds and thresholds in both live and restored data.
On a cadence of N whole days, due day numbers are multiples of N. Other
days close after politics without changing values, bands or draw counts.
The calendar head still tracks every midnight. Increment 4 owns settlement.

## IMP-058 effect deadlines

MAGIC indexes the earliest live expiration, portion boundary, held
maintenance or periodic payload by actor and simulation eligibility.
Expiry at the same instant precedes a pulse. Re-query after each
publication. Only live owners and the exact unfinished dispatch survive
a yield. The [timed effect contract](../../../design_docs/development/MAGIC_TIMED_EFFECTS_CONTRACT.md)
defines FIFO extension, parallel refresh and phase retention.
Calendar-relative freeze shifts all outstanding endpoints by actual
simulated elapsed time. Gameplay units use the locked normal rate and
the fractional carry, independent of how quickly the interval is
simulated. No wall clock or offline progress. Preserve the existing
condition, object, outdoor, career, QUEST and FACT tie ordering.
