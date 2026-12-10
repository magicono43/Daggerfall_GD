**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](../../../design_docs/development/STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

# Current activity and exhaustion interfaces

**Water integration, 2026-12-10:** Performed submerged intervals now use the
user-approved DFU breath/drowning baseline through `actor.breath:policy/player`.
MAGIC's genuine final-source underwater transition restores ordinary reserve
once; source hydration does not. Native current fractional decrement state and
policy compatibility are checked independently from air recovery. See the
[breath contract](../../../design_docs/development/BREATH_ACTIVITY_CONTRACT.md)
and [focused evidence](../../../design_docs/development/evidence/MAGIC-UTILITY-MOVEMENT-2026-12-10.md).

**PH-16 R1 rest, 2026-12-08:** `actors.rest` is the checked CHAR rest boundary.
It reads current career flags/live values, shares RULE recovery arithmetic and
coherently applies capped pools plus raw Medical per completed eligible sleep
hour. It does not invoke exhaustion or reset breath/ordinary clocks. One assigned
hour result lives only until TIME releases it; other CHAR writes wait for that
acknowledgement. Native capture rejects active/pending rest. See the
[owner/lifetime contract](../../../design_docs/development/REST_ACTIVITY_CONTRACT.md)
and [focused evidence](../../../design_docs/development/evidence/PH-16-R1-2026-12-08.md).

Use the [state lifetime policy](../../../design_docs/development/STATE_LIFETIME_POLICY.md),
[ordinary state contract](../../../design_docs/development/ORDINARY_ACTIVITY_STATE_CONTRACT.md)
and [combat/impact contract](../../../design_docs/development/COMBAT_IMPACT_STATE_CONTRACT.md).
Original increment acceptance/evidence remains historical; it does not require old
receipt tables, arithmetic replay, checkpoint prefixes or legacy restore support.

CHAR owns pools/practice and accounting; MOVE owns performed motion; TIME owns
eligible intervals. DATA/RULE supply published replaceable values and formulas.
`activity_owner.gd` is a CHAR helper, not another actor store.

## Current state and requests

`activity-state-v1` has fixed current clocks/interval owner, fractional fatigue and
practice remainders, at most one current swimming roll, four event cursors, breath
schedule and current depletion-continuation counters. There is no saved collection
of completed segments, events, checks, episodes or settlements.

`actors.activity_intake(owners, request)` uses `actor-activity-v2` with session,
actor, caller, operation, content, revision, kind, context, clock, providers and
source. Current owner bindings and typed attestations remain required. Segment
clocks must follow the accounted cursors; discrete events use scoped `kind-N`
sequence identities. Old completed operations cannot become fresh work.

One pending request/result or calculation lives in runtime per actor. Exact retry
returns the assigned result without another cost/practice/RNG application. Changed
work waits/rejects. After accepting it, the producer calls
`actors.acknowledge_activity(owners, original_request, result)`. CHAR checks the
original result, releases the interval owner's performed proof through
`release_activity`, then forgets it. Release failure retains only unfinished work.
`activity_receipt`/projection receipt access is for this in-flight result, not a
queryable history. Scope retirement discards abandoned runtime work.

## Exhaustion and persistence

Only the current recovery episode survives while its required stop, threat,
time/recovery or lethal-prevention phases remain unfinished. Exhaustion actions
are `advance` and `resolve`. Positive fatigue alone does not bypass required owner
resolution. A final exhausting strike finishes its contacts/practice first.
Acknowledged resolution removes the episode and completed depletion/strike work.
Generic fatigue intake keeps only its outstanding producer acknowledgement; its
resolved transition/counter is removed by `release_vital` once that consumer closes.

Breath uses current reserve/schedule; swimming retains its assigned roll only
through the current cadence. Existing rates, practice caps, RNG ownership,
pre-depletion ordering and mod precedence are unchanged; consult CHAR-020/022/023
and the current contracts for rules. Do not use old serialized roll/episode tables
as required proof of current totals.

Current native envelope: `char-native-v4`. Save requires settled activity; generic
actor reconstruction rejects unresolved runtime activity. Supporting a new pending
SAVE boundary needs its own owner contract, not a restored completed journal.
Fresh save/load sets current state without recharging fatigue, awarding practice
or rerolling. Older activity/save formats intentionally have no migration.

Focused current selectors: `verify_m2_persistence.ps1 -Activity` and `-Consequences`;
use independent headless/rendered modes for an authorized affected change. The old
history-based courses are not current acceptance gates. No comprehensive run or
export is authorized by this document.
