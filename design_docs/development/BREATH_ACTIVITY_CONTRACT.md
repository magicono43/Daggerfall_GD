# Submerged breath and magical protection

Bounded integration authorized by the remaining magic assignment and the user's
2026-12-10 **“Adopt DFU baseline”** clarification. This closes the previously
unselected consumption/zero-breath rule for the implemented player water adapter;
it does not qualify unrelated guild benefits or arbitrary NPC swimming.

## Definitions and ownership

`actor.breath:policy/player`, `breath-policy-v1`, supports ordinary shipped →
ordered package → captured loose precedence with atomic candidate rejection and
session content locking. `content/actors/breath.json` is the complete example.
`decrement_usec` is simulated microseconds (1,000–1,000,000,000), `amount` is
reserve units (1–1,000,000), `racial_restore` declares exact bounded restoration
odds, and the qualified zero policy is `lethal`. Unsupported zero policies,
malformed odds or nonpositive cadence reject; they do not silently fall back.

The baseline is one unit each 1.25 eligible simulated seconds: DFU's twentieth
classic update at 0.0625 seconds per update. Effective inherited Argonian benefit
restores the decrement with probability one-half. The existing CHAR maximum is
floor(live Endurance/2). Source evidence is read-only DFU `PlayerEntity.cs`
`FixedUpdate` and `GameManager.cs` `classicUpdateInterval`, covered by DFU MIT
behavioral provenance. Current native representation, named RNG and CHAR lethal
coordination intentionally replace Unity's frame tally and zero sentinel.

MOVE alone supplies performed physical activity and actual submersion, excluding
cosmetic camera motion. The breath context is `{holding,breathable}` with an
optional explicit `water_breathing` boolean. A protected underwater actor is
neither holding ordinary breath nor breathing air. Contradictory protection and
holding reject. Ordinary air recovery remains the existing instant/gradual
CHAR policy; magic does not rewrite that policy.

## Consumption and source transitions

CHAR's activity intake integrates only performed eligible simulated time. It
retains a fractional decrement phase and policy signature in current
`activity.breath` while holding, and uses the existing named `progression` RNG for
inherited racial checks. Assigned draws remain only until that exact unfinished
intake commits and its required consumer releases it. An exact retry cannot
reroll, consume the interval twice or apply another fatigue/practice award.

Zero reserve enters the existing CHAR direct lethal/prevention boundary with
explicit `cause:drowning`, not an arbitrary damage amount or a scene callback.
The existing internal `char-exhaustion` caller identifies CHAR's direct survival
continuation; the operation is `drowning-<performed-activity-operation>`.
Required provider failure retains that actual unfinished settlement. Prevention
and death are real CHAR results. Completed processing is released; the current
death fact, when applicable, remains gameplay state.

MAGIC's coherent live source publication captures the previous effective Water
Breathing capability and its source-selected end policy. It calls
`activity.magic_breath_transition` once after the new source state is installed.
Only the genuine final protected-to-unprotected transition at an actually
submerged pose grants full current ordinary reserve under `full-on-last-end`.
`preserve` grants none. Ending a nonlast source or ending in air grants none.
No standing source activation/rebuild performs this operation. Numeric CHAR
source rebuilding and actual swim/flight movement remain their own owners.

## State lifetime and native capture

| Current record | Owner / purpose | Required consumer / release |
| --- | --- | --- |
| Reserve and recovery state | CHAR; current survival resource | Live water/air activity, vitals UI, SAVE; retain for gameplay lifetime |
| Fractional decrement phase and content signature | CHAR; next eligible decrement | Activity and native validation; remove when ordinary holding ends |
| Assigned racial draws | CHAR; finish one outstanding activity | Same intake only; remove on acknowledged result or scope retirement |
| Pending drowning result | CHAR; finish actual lethal handoff | Activity/MOVE and lethal consumer; release when settled |
| Previous/new protection publication facts | MAGIC; coherent source-end handoff | CHAR; release with completed MAGIC publication |

Native SAVE contains current owner state; genuine unfinished source/activity or
lethal work blocks capture. Restore validates current policy signatures and
remaining phase, sources and physical water context before gameplay readiness.
It invokes no source-end refill, admission, cast, racial check, drowning or
activity replay. Changed required policy rejects without partial hydration.
No completed action journal or historical format migration is introduced.

Focused evidence and the remaining real-provider limits are recorded in the
[delivery ledger](evidence/MAGIC-UTILITY-MOVEMENT-2026-12-10.md). Comprehensive
checks and Windows exports remain deferred, awaiting explicit authorization.
