**PH-29, 2026-12-16.** [CHAR advancement](SKILL_ADVANCEMENT_CONTRACT.md)
uses the existing committed practice batches. A live check considers just the
counters changed together in that settlement. Movement, climb and recovery
keep their existing clocks, costs and acknowledgement lifetimes. Default
practice survives until a qualifying sleep endpoint consumes it.

**Movement traits, 2026-12-12.** Activity settlement preserves the published
race and career inputs. The [CHAR read port](../../main_project/scripts/char/README.md)
can reuse their interpretation while CHAR reports the latest actor revision.
The MOVE bridge still compares current trait and traversal facts for its narrow
revision. Restrictions and source qualification stay live. Native reconstruction
starts with a new binding and stores no prepared movement traits.

**Climbing C1 extension, 2026-12-03:** The same CHAR activity owner admits actual climbing intervals (including secure idle and ledge positioning), climb-check uses and once-only rappel completion. MOVE reserves custody before resolving a check; assigned RULE/RNG results survive only until CHAR acknowledgement and the physical decision finish. A lost acknowledgement retries the same outcome. TIME releases the performed proof after acknowledgement; an unperformed interval proposal interrupted by zero-time event delivery/depletion is explicitly discarded without advancing its clocks/costs. No cumulative receipts or old-save migration is added. See [climbing contract](../../main_project/scripts/move/CLIMBING.md) and [execution ledger](evidence/IMP-040-C1-2026-12-03.md).

**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

# Ordinary activity — compact current state

**PH movement pipeline, 2026-12-12.** CHAR checks its detached activity
policy on preparation for the current content ticket. Preview and intake
select the first applicable activity from that priority order using each
freshly validated motion. Both still invoke the selected RULE rate. The raw
segment calculator validates its complete inputs independently. Ground
capabilities read current vital gates and cursors without copying unused
pools, limits or units. Inherited CHAR projections retain their dispatch.

For an ordinary unsplit step MOVE transfers its privately constructed
envelope to its proof slot. Only the pure stock CHAR validator sees this
private input. A replacement receives a detached proposal so it cannot
alter the proof later. The pending request, TIME capture and retained
TIME proof stay independent. Split work still renews custody and establishes
its first intake revision after the older result is acknowledged. Release
drops MOVE's reference without clearing a clock still needed by same-step
rappel completion. Retirement drops outstanding scope references. The
[release fault and exact comparison](evidence/PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md)
cover the unchanged SAVE boundary.

**PH request validation, 2026-12-12.** The CHAR entry points validate
`actor-activity-v2` through the same closed schema on every call. Each
dictionary has bounded fields and actual String keys. Every leaf must be
a checked String, integer or boolean. There is no opaque extension payload
or valid floating-point leaf. This enforces the plain-value boundary
without a second recursive walk. Schema extensions must retain those
checks or explicitly validate any new open-ended payload.

MOVE checks the proposal before travel. After displacement, compatible
intervals may merge and changed motion or source revisions can split them.
TIME retains performed proof. CHAR checks the resulting segment under
custody on preview, checks again on intake and validates acknowledgement.
No validation result carries across a mutation or callback. Current-state,
depletion, failed release, retry and save-flush rules below still apply.

**User-authorized simplification, 2026-12-02.** This replaces ordinary activity's
receipt retention and the subsequent checkpoint/hash repair. The user explicitly
declined save compatibility and preservation of the old sustained-player tests.
Combat bookkeeping is a separate later increment. See [execution evidence](evidence/ACTIVITY-SIMPLIFICATION-1-2026-12-02.md).

## Ownership and state

CHAR still owns fatigue/practice and current activity accounting. MOVE owns actual
physical movement and retains performed work until settlement. TIME owns eligible
intervals. DATA/RULE supply the unchanged selected rates, modifiers and formulas.
This changes bookkeeping, not gameplay values, ownership or mod precedence.

`activity-state-v1` has twelve fixed fields:

| Field | Purpose |
| --- | --- |
| `schema` | Explicit current-state format |
| `game`, `simulation` | Current accounted microsecond cursors |
| `interval_owner` | One bound authoritative interval supplier |
| `fatigue_remainder` | Fractional fatigue numerator over one game minute |
| `running_remainder` | Progress toward the next running-practice cadence |
| `swimming_remainder`, `swimming_check` | Current swimming cadence and its assigned roll only |
| `last_events` | Four fixed scalar cursors: jump, climb-check, rappel-complete, breath |
| `breath` | Current breath schedule, without a history |
| `resolved_count`, `resolved_transition` | Fixed current continuation counters/cursor; a generic fatigue producer's completed depletion remains accounted only until its acknowledgement and receipt release |

There are no activity receipts, elapsed-interval collections, event/roll histories,
completed recovery episodes, checkpoint prefixes, digest chains or hash caches.
No old activity arithmetic is replayed to validate a current snapshot. Current
values and remainders validate against locked definitions and owner constraints.
DATA/save integrity fingerprints elsewhere remain outside this activity change.

## Lifetime of tracking

The [rat-kiting repair](evidence/PH-RAT-KITING-2026-12-06.md) removes unnecessary
enemy-COMBAT requests to settle performed running every frame. Sleeping residents
and already settled attack recovery are not potential CHAR writes. COMBAT retains
the pre-admission/contact/retry boundary; MOVE retains its normal activity batching,
depletion/rate/event boundaries and mandatory save flush. Comparison of the same
720-tick course checks final actual pools, clocks, fractional remainders, practice,
breath and RNG exactly. Only technical batch revisions/cursors are excluded;
there is no change to accounting formulas, current-state format or debt custody.

- A live actor may have one in-flight activity calculation or committed result.
  It is runtime coordination, not a field in the saved actor record.
- Exact redelivery while acknowledgement is pending returns the same committed
  result. Changed work is rejected. Other actor writes wait for acknowledgement.
- The interval owner releases its performed proof through CHAR's checked
  acknowledgement. CHAR then forgets the request/result immediately. A failed
  release retains the result for retry; release is idempotent against that result.
- MOVE can have its current/queued performed requests, and the real local TIME
  bridge allows at most two proof entries. Both forget completed work. Discarding
  a scope clears abandoned work; stale callbacks cannot finish a replacement.
- An old segment cannot reapply because its accounted clock is obsolete. A
  zero-time movement event uses its kind-specific scalar cursor. Events are named
  `kind-N`; completed IDs cannot be reused under fresh request revisions.
- Only a current swimming roll is saved while its cadence remains unfinished.
  Calculation-only assigned draws may survive a technical retry, then disappear
  when the request commits. Completed rolls are not stored.
- Exhaustion retains only its current recovery episode while required phases
  remain. A completed episode is forgotten on acknowledgement. An ordinary
  depletion's transition is removed when resolved; completed combat/vital records
  retain their existing protocol until the separate combat increment.

## Native persistence and intentional break

The follow-up [combat/impact simplification](COMBAT_IMPACT_STATE_CONTRACT.md) advanced
CHAR to v3 and MOVE to **`movement-native-v3`**. The later Stealth extension advances
current CHAR to **`char-native-v4`**, without changing ordinary activity state.
Native owner/profile consumers use those explicit versions. Prior formats are unsupported; no reader
migration or compatibility qualification is part of this increment. Start a new
session. Historical P2/P3 compatibility claims describe their previous versions.

Save requires no in-flight activity calculation/result/recovery or physical debt.
Only the fixed current state is saved. Restoration sets it without replaying past
fatigue, practice or RNG. MOVE/TIME clocks and the jump sequence are cross-checked
before readiness. The ordinary first jump after load remains a current requirement.

MOVE no longer saves the completed jump's activity result. Its separate current
physical reconstruction API uses `move-air-checkpoint-v2`, without that duplicate
result. This is a single caller-held physical snapshot, not an accumulating
activity checkpoint/history system. Current actor revision, physical serial,
pose and air state must still match, preventing consequence rewind.

## Verification scope

`verify_m2_persistence.ps1 -Mode headless|rendered -Activity` runs the new focused
owner checks, actual stock M2 play/save, normal process exit and a separate cold
reader. Owner-only MOVE/TIME/recovery facts are labelled controlled; gameplay entry,
movement/physics/combat and native save/load use real production owners. The new
tests supersede the removed `-EncounterRetention` course; old tests depending on
receipt collections are not preserved or qualified here.

Combat, lethal-effect, physical-impact and other owners' historical ledgers are
outside this first increment. Fixed ordinary activity size does not imply that the
entire game save has no other history. Comprehensive checks/exports remain deferred
awaiting explicit user authorization. This increment does not accept P3 or M2.
