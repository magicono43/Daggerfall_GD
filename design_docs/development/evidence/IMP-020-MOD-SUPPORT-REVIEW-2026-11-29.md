**Follow-up, 2026-11-29:** The user subsequently authorized repairs. F1–F3 are repaired and focused reevaluation passed; see [repair evidence](IMP-020-MOD-SUPPORT-REPAIRS-2026-11-29.md). The initial review snapshot below retains its original read-only scope, findings, source identities and timing. Comprehensive qualification/exports still require separate explicit manual user permission; parent acceptance and M2 remain open.

# IMP-020 — Review Mod Support, 2026-11-29

**Outcome: review performed across all four delivered increments; three actionable
validation/consumer gaps. Repairs are not implemented.** Increment acceptances
remain intact. Comprehensive qualification, exports, parent acceptance and M2
remain open.

Reviewed revision: `331858d4de54873fc07fa96ef0332c6f0061fea0`; initial working tree
clean. Start: **2026-11-29 12:21:31 EST (UTC−05:00)**. Initial estimate: 35–60
minutes. End time and cleanup are recorded below. This assignment authorized
review/evidence documents and disposable probes only. Production code, maintained
tests, shipped content and contracts were not edited; no agents, other chats,
commits, branch changes or exports were used.

## Prioritized findings

### F1 — P1: malformed interval divisor passes validation and publishes

**Affected customization:** `combat.enemy-attacks:profiles`, `enemy-attacks-v1`
package/loose patches and replacements. An object-valued `interval_divisor` is
accepted as if it were a valid positive integer. It can reach gameplay arithmetic
and produce an erroneous zero interval instead of configuration recovery.

**Boundary and evidence:**
[enemy_attacks.gd:17](../../../main_project/scripts/data/enemy_attacks.gd#L17)
converts `interval_divisor` to float in the interval-envelope calculation **before**
the positive-integer check at line 18. `float({})` raises a GDScript error; the typed
String function returns its empty default. The registry interprets that empty
String as success at
[definition_registry.gd:345](../../../main_project/scripts/data/definition_registry.gd#L345).
There is no error monitor around that adapter call.

**Reproduction, actual MOD/DATA path:** the disposable `review.npc` folder package
patches `stock` with `{"interval_divisor":{}}`. Real discovery/rescan, dependency
planning and `DefinitionRegistry.prepare` return `ok:true`, with no issues;
reserve/commit succeeds and the published field remains a Dictionary (Variant
type 27). Calling the actual pure RULE `interval_ns` on that published profile
emits a conversion error and returns **0**. This is a registry publication and
arithmetic probe, not a complete CORE menu/encounter pass. Both errors were
captured explicitly; process exit 0 is **not** being treated as error-free
verification. See `malformed_package`, `malformed_commit`,
`malformed_published_type`, `malformed_interval_result` and
`malformed_consumer_errors` in the [probe results](../../../main_project/tests/.runs/imp020-mod-review/probe-results.json).

**Smallest repair:** validate the divisor's type/range before any conversion or
arithmetic; perform the envelope calculation only after all its operands pass.
Add maintained publication coverage for malformed operand types, asserting a
reported issue, no active ticket and no gameplay arithmetic. Monitoring validator
errors at the shared registry boundary is an optional defensive follow-up, not a
requirement to redesign all adapters in this repair.

### F2 — P2: complete sensing replacement has a hidden `stock` dependency

**Affected customization:** replacing `npc.sensing:policies` with supported stable
profile IDs and updating every archetype reference. A composition with all explicit
references satisfied can publish, yet fail every ordinary sensing update because
the owner also requires an unreferenced profile named `stock`.

**Boundary and evidence:**
[sensing.gd:318](../../../main_project/scripts/npc/sensing.gd#L318) calls `_prepare()`
without an observer before visiting the roster. `_prepare` selects literal
`stock` at [line 70](../../../main_project/scripts/npc/sensing.gd#L70). DATA checks
the archetypes' actual explicit/legacy references, not this additional dependency.
The ordinary shell classifies a failed sensing update as required-service loss
([session_shell.gd:110](../../../main_project/scripts/session/session_shell.gd#L110)).

**Reproduction:** a real folder contribution replaces the sensing resource with
one complete `review-sense` record, using the shipped policy values, and patches
all four shipped archetypes to that ID. Real MOD discovery and DATA reference
validation succeed, reserve/commit succeeds, and the custom query succeeds.
The actual sensing owner's `_prepare("review-actor")` succeeds, while its
unconditional `_prepare()` fails `missing`, `Definition record is absent: stock`.
The owner probe uses a controlled actor projection and a small core carrying the
real published registry; it does not run a real session's `advance` or reproduce
the shell hold. That downstream consequence is **code-inspected**, not a claimed
full encounter result. See `replacement_prepare`, `custom_profile`,
`observer_prepare`, `stock_profile` and `unconditional_prepare` in the probe results.

**Smallest repair:** remove the unconditional baseline-profile load and prepare
each observer's resolved profile before consuming its policy. Keep the documented
legacy stock mapping for archetypes that omit `sensing`; those references must
still fail validation if stock is absent. Cover replacement/reordering with no
stock, empty rosters and legacy omissions through real publication plus sensing.
If stock were instead intentionally mandatory, that restriction would need explicit
contract and whole-composition validation; it is currently an undeclared consumer
assumption, not a documented replacement limit.

### F3 — P2: published permanent Speed zero conflicts with COMBAT's input domain

**Affected customization:** authored archetype attributes. The archetype validator
allows every attribute, including Speed, in 0..1,000,000 at
[enemy_archetypes.gd:94](../../../main_project/scripts/data/enemy_archetypes.gd#L94).
CHAR construction preserves the assigned permanent value. However,
[actor_state.gd:36](../../../main_project/scripts/char/actor_state.gd#L36) requires
permanent Speed **1..1,000,000** for attack capabilities. COMBAT queries that
projection before restriction/no-intent handling at
[combat/enemy_attacks.gd:191](../../../main_project/scripts/combat/enemy_attacks.gd#L191).

Thus a schema-valid mod can publish an actor that cannot satisfy a required
ordinary update. The shell's attack-failure path acquires simulation/input recovery
holds; retry cannot repair the locked definition. This is distinct from supported
**live** Speed zero, which is floored by the authored attack pacing policy.

The direct adapter probe confirms that a complete shipped archetype with only
`attributes.speed` changed to zero validates (empty reason). A fresh full-composition
course then published that package patch and constructed/registered the actual
enemy through NPC/CHAR/ITEM/LOC/MOVE. Both `CHAR.attack_capabilities` and the actual
COMBAT update returned `invalid_actor`, `Unsupported attack Speed.` See the
[43-assertion diagnostic result](../../../main_project/tests/.runs/imp020-mod-review/project/tests/.runs/mod-review-fresh/result.json),
including its three explicit review assertions and `review_zero_speed_*`
observations. This reproduces the publication-to-behavior defect without direct
actor-cache mutation. Shell hold behavior remains source-inspected.

**Smallest repair:** align archetype publication with the delivered positive
permanent-Speed timing contract, rejecting zero Speed before publication. Preserve
zero live Speed support. Add maintained coverage through publication/construction
and COMBAT, including actors without an attack intent; do not turn the failure
into an arbitrary timing fallback.

## Reviewed boundaries and evidence matrix

Authority: [IMP-020](../tasks/IMP-020.md), all four acceptance/execution records,
[construction](../NPC_CONSTRUCTION_CONTRACT.md),
[sensing](../NPC_SENSING_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md) and
[commitment](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md). Reviewed the linked approved
NPC-005/007–011/013–015, LOC-013, COMBAT-015/016 and RULE-019 specifications,
their A01 approvals, PROJECT-DATA-D01 and approved GAD-01/02/07/09/10/11. Review
proposals do not add authority. Source decisions remain replaceable project/DFU
baselines, not original-executable parity claims.

| Boundary | Reviewed extension and actual consumer | Evidence / result |
| --- | --- | --- |
| Discovery/precedence/publication | Real folder discovery, explicit enabled plan, ordered shipped → package → captured loose contributions, field/provider provenance, atomic candidate and reserved publication | Fresh small probe: package wind-up 200,000,000 ns overridden by loose 300,000,000 ns; query unavailable before commit; post-commit preparation rejected as locked. F1 is a validation bypass within this path. No ZIP-specific fresh test. |
| Archetypes/construction | Stable typed archetype/body/loadout/slot IDs; full nested field replacement for patches; health/level/setup, team/reaction, body, fixed/generated gear, authored candidates | Traced registry → NPC retained operation → actual CHAR/RULE/ITEM/MOVE/LOC. No assumed row index/label identity found. Required typed refs reject; optional missing templates are explicitly skipped. F3 concerns the supported attribute domain. Earlier 106-check construction reports remain version-scoped. |
| Sensing | Stable per-archetype profiles, geometry/uncertainty, illusion percentages, Stealth cadence, memory/prediction, alert, scoring and infighting | F2 reproduced at real publication plus isolated actual-owner preparation. Current attack course also exercises real sensing setup; wider earlier sensing behaviors retain historical evidence and source-inspection limits. |
| RULE hook | `npc.remaining-hidden`, `stealth-formula-v1`, `(Dictionary)->int`; scoped invocation, bounds, owned percentile and retained practice | Source trace: startup declaration → formula registry signature/plan/provenance/lock → NPC invocation → RULE percentile complement → CHAR practice. No fresh executable package activation or replacement-hook integration claim. Failed invocation returns failure; no silent builtin fallback. |
| Movement | Per-archetype classic/enhanced policy, rational strafe, retreat, speed/spacing/timing, hazard/traversal, independent door capabilities and clearance | Current movement headless report and reload match source; source trace into actual MOVE motor and profile surface checks. Some profile variations in maintained cases directly alter detached parameters: controlled consumer evidence, not package qualification for every field. |
| Attack | Per-archetype cadence/opportunities, positive captured timing, reach/scale/cones/prediction, movement permission | Current independent 161/167 attack reports match source. Actual source/target/timing retained; contact uses current capsule/LOC space; no damage formula duplicated. Fresh F1 probe reaches published profile and real RULE math. Omnidirectional geometry test uses a detached profile: consumer-only evidence. |
| Preferences | Stock checkboxes → `StartupSettingsOwner.apply` → sensing effective flags; persistence is separate | Source trace plus versioned sensing rejection/failed-save evidence; current movement report covers actual Enhanced handler, fresh default On, explicit saved Off and four fresh-process checks. Bash capability remains independent of Enhanced. No fresh physical-input check. |
| Lifetime/identity | Origin identity survives matching replacements; new IDs use adding provider; point-profile caches keyed by content ticket; run-long lock; scope/geometry invalidation and retained attack obligations | Source inspection and current report assertions. Reordering uses dictionary IDs, not array offsets. Full replacement removes omitted records; there is no general delete operation. F2 exposes the missing whole-composition consumer requirement. |

## Verification, freshness and limitations

Compact evidence root:
[`main_project/tests/.runs/imp020-mod-review/`](../../../main_project/tests/.runs/imp020-mod-review/).
`review-source.zip` preserves `probe.gd`, the custom course and the exact disposable
source edits; `run.ps1` preserves the launch command. It uses Windows Godot
**4.7.2 stable**, isolated APPDATA/LOCALAPPDATA and disposable package/settings
roots, leaving active user mods and external data untouched. The four real DATA
adapters are composed in the small registry probe; it does not claim the entire
startup adapter composition. A representative ordinary invalid `windup_ns:0`
returns the required positive-timing error; malformed divisor is the contrasting
failure. Expected conversion diagnostics and the existing certificate-store
diagnostic remain explicit in logs.

The [source audit](../../../main_project/tests/.runs/imp020-mod-review/source-audit.json)
compares all captured inputs in the relevant historical reports against this
revision, rather than trusting acceptance/counts as freshness:

- Latest attack headless `b6589fe…` (161), independent rendered `47af701…`
  (167), and movement headless `e544e76…` (140 + 4 fresh-process) each match all
  **1,087 recorded source hashes, five project/native/bank inputs and 134 guarded
  classic source files**. These are reused bounded passes, not new executions or
  whole-project qualification. Current source identity is pinned separately.
- Earlier construction/sensing/movement reports have explicit changed-input
  lists (13–22 differences among the passing primary reports examined). They are
  historical evidence, not blanket current passes. Their original audits,
  freshness exceptions and acceptance records are preserved. The historical
  95-check failed construction run is also retained as a failure.
- No comprehensive suite, broad regression/stress/platform sweep, export or fresh
  rendered run was performed for this review. Source/validation findings do not
  require a new rendered pass. Existing rendered results remain independent.

Probe setup attempts are retained honestly: an initial missing disposable settings
directory caused profile initialization failure and a follow-on probe timeout;
an initial course sandbox outside its copied project's `.runs` was rejected;
a 60-second course attempt timed out; reuse of that partial storage then let
startup publish before the course wrote its mod and produced fixture failures.
Those are probe setup failures, not additional product findings or suite passes.
The corrected course uses a fresh sandbox and a bounded shortened diagnostic
selection; it does not alter the maintained inventories.

The corrected full-composition diagnostic exited 0 with **43 expected assertions**,
including real publication, invalid-policy rejection, actual registration and the
three F3 assertions. It deliberately returns before the rest of the maintained
attack/sensing course and retirement cleanup: it is **inventory-incomplete**, not
a 161-check suite pass. Its exit diagnostics report nine leaked ObjectDB instances
and three resources in use. These are retained as limitations of the shortened
probe, not suppressed or represented as a clean production suite. No claim about
production cleanup follows from it. All owned engine children returned before
artifact cleanup. Its initial full-composition preparation measured 21.239 seconds;
this is an observation, not a new performance gate.

## Documented limits and unverified real integrations

These limits are not new defects against the accepted bounded delivery:

- Course archetypes and dry authored placement are not a full classic creature,
  ambient selection, RDB population, WORLD streaming or full-entry implementation.
  Initial flying/swimming placement remains unavailable. Declared movement modes
  still need real medium/effect providers and valid physical space.
- Only supported strict schemas and policies are moddable. Nested objects are
  replaced as complete field values; partial nested merge, arbitrary scripts,
  custom collider meshes, cleaves, ranged/spell cadence and new locomotion systems
  are not implicitly supported by these four adapters. Missing optional visual
  media is not a prerequisite for the current neutral-capsule gameplay course.
- Formula registration is a declared trusted interface. This does not qualify
  an executable package loader, Luau sandbox or unrestricted callbacks.
- Hit resolution, effect/restriction facts, RULE-012 source-route selection and
  door responses remain explicitly controlled in the courses. No controlled hit
  receipt counts as real damage, and no door acknowledgement counts as mutation,
  links or noise. Body contacts and actual movement/gear/source checks are real.
- The 34-NPC-plus-player observation, with most actors attack-disabled, remains a
  bounded composition observation, not active-population/full-entry performance.

## Deferred authorization ledger — unchanged

| Obligation | Status after this review |
| --- | --- |
| Review across all four increments | Performed; F1–F3 await user repair decision. Increment acceptances preserved. |
| Production repairs / maintained regression additions | Not authorized or implemented by this review. Proposed smallest corrections above. |
| Comprehensive IMP-020/project checkpoint, broad regression/stress/platform sweeps, Windows debug/release checkpoint exports | **Deferred until this review is complete AND separate explicit manual user permission.** Review completion is not that permission. No gate waived or counted passed. |
| Real IMP-019/041 physical damage and RULE-012 material/component route, COMBAT-012 displacement | Open real-owner joints. |
| IMP-034/064 MAGIC restrictions/concealment/protection | Open real-owner joints. |
| IMP-042 doors, locks/holds, mutation, links, occupancy and noise | Open real-owner joint. |
| IMP-021 corpse/loot, IMP-029 quest death | Open. |
| IMP-023/native NPC/equipment SAVE, coherent partial operations and independently released attack persistence | Open; retained in-memory receipts are not native SAVE. |
| WORLD population/streaming/full entry and realistic active population performance | Open. |
| Physical-device qualification, parent acceptance and M2 | Open; automated simulated input and increment acceptance do not close these gates. |

## Documentation, cleanup and completion

The task, backlog and readiness record now point to this review outcome; original
increment execution/audit/acceptance history is unchanged. No production repairs
or acceptance decisions were made. Final source-manifest comparison found **zero
changes** in production scripts, maintained tests, content and configuration.
`git diff --check` passed. The four changed documents are this report,
`tasks/IMP-020.md`, `TASK_BACKLOG.md` and `IMPLEMENTATION_READINESS.md`; changes are
uncommitted for GitHub Desktop review.

After all owned child invocations returned, cleanup removed **1,835 reproducible
files / 214,954,063 logical bytes** from this review's copied project and isolated
engine caches. A nonempty source archive was independently verified against
**1,478 SHA-256 entries**; **41 child evidence files** remained at original paths
with unchanged hashes. See the [cleanup manifest](../../../main_project/tests/.runs/imp020-mod-review/cleanup.json).
The root retained 64 files / 8,974,709 logical bytes at the final sample (before this
documentation update), including compact source audit, probes, original failures
and corrected results. No full review-owned build remains. No allocated-space
claim, unrelated artifact sweep or external/source-data deletion was made.

The exact previous human-review marker at `verification-rendered-47af701…` was
read; its recorded PID 18200 was not present in the non-elevated check. That
pre-existing root was left untouched rather than claiming cleanup authority over
its current human-review state. No running engine was killed except the two
timed-out children created and owned by this review's runner.

**End: 2026-11-29 12:36:17 EST (UTC−05:00); elapsed 14 minutes 46 seconds.**
This completes the assigned review and documentation, not repairs, comprehensive
qualification or parent acceptance.
