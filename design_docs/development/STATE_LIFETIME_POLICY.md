**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

# State lifetime policy

**PH-16 R1, 2026-12-08:** The
[rest contract](REST_ACTIVITY_CONTRACT.md) applies this policy to active rest,
CHAR hour delivery, required end consumers and the calendar/scheduler paths it
uses. CORE releases delivered ordinary intervals before minting the next;
rest releases each settled segment/hour/end result. Only current owner cursors,
uncertain work and one undismissed UI outcome survive for their stated purpose.
No active-rest SAVE, completed tick/segment ledger or future-award backlog exists.

User direction, 2026-12-02: tracking exists only while it has a practical purpose.
Remove it when that purpose ends. This is the standing interpretation of owner
requests, retained outcomes, retry safety and persistence in current/future work.
It supersedes older instructions to keep completed processing histories or compact
them into checkpoint/hash prefixes. Approval history and gameplay rules still stand.

## Choose a purpose and an end

For each record, identify its owner, required consumers and release condition.
Keep the smallest current request/assigned result/phase cursor that can finish
outstanding work without applying costs, damage, grants or random decisions twice.
Do not discard committed work before required consumers finish. Once they finish,
release their delivery receipts and the coordinating record, including auxiliary
indexes, AV dedup entries and old-scope diagnostic copies.

Use current state and scoped cursors to reject obsolete delivery. A completed
request need not remain queryable after another action or owner removal. A limit
such as 4,096/65,536 historical actions, periodic compaction, digest chain or replay
validation is not an acceptable substitute for ending a record's lifetime.

Misses also have a purpose: deliver their outcome/sound/reaction, then forget their
processing data. Playback may continue using its own active voice/animation. It
does not require the attack's numeric/result tree to remain alive.

## Current facts have their own lifetime

Current health/practice, remaining cooldown, active effect, item condition,
applicable NPC memory, quest journal, world discovery and corpse/death identity
can legitimately outlive an action. Save those facts directly. Remove them when
their own owner-defined purpose expires or their owning entity is permanently
discarded. Do not confuse approved gameplay history/knowledge or source metadata
with a debugging/processing trail. Do not clear required provenance, unknown classic
action metadata, content definitions or player saves under a general cleanup rule.

## Persistence, verification and interpretation

SAVE coordinates current owner snapshots. At supported settled boundaries there
are no completed action ledgers to serialize or replay. If an approved boundary
supports unfinished work, save only that actual work with its necessary assigned
decisions; otherwise reject saving clearly until it settles. Current capture
fingerprints, definition compatibility hashes and a single caller-held physical
snapshot are not accumulating action-history machinery.

Activity/combat/impact currently use `activity-state-v1`, `move-air-state-v2`,
`physical-native-v2`, `player-attacks-native-v2`, compact `lethal-state-v2`, and native
envelopes CHAR v4 /MOVE v3 /combat v2. Stealth sensing uses native v2
and a single current minute cursor. Their older saves/history-course expectations
are intentionally unsupported; do not restore them to make an old fixture pass.
No general backwards-compatibility or old-test-preservation requirement follows
from historical component acceptance. A specifically assigned compatibility task
must state its own scope rather than silently reintroducing journals.

Test successful, rejected, interrupted, retried and retired work through the owner
boundary. Assert that effects occur once and completed records/indexes disappear;
exercise enough repetitions to catch accidental accumulation when relevant. Do not
weaken gameplay assertions or infer whole-project completion from a scoped check.
Comprehensive checks/exports still require explicit user authorization.

Current details: [ordinary activity](ORDINARY_ACTIVITY_STATE_CONTRACT.md),
[combat/impacts](COMBAT_IMPACT_STATE_CONTRACT.md),
[native owners](SAVE_NATIVE_OWNER_CONTRACT.md). Existing legacy code and old
fixture courses are not templates for new work. Follow current owner interfaces;
if a touched owner still accumulates processing records, report the dependency and
correct it within the assigned scope instead of copying it to another owner.
