# Resource effect increment — December 10, 2026

**Independent follow-up review:** See the [resource/condition mod review and
repairs](MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md) for current package/
loose resource evidence and bounded reuse. Original dated execution statements
below retain their historical scope.

Start: **08:23:55 EST** (13:23:55 UTC). Scope: approved MAGIC-017/018/019
resource damage/healing/regeneration and paired transfer under IMP-034/058.
The [resource contract](../MAGIC_RESOURCE_EFFECTS_CONTRACT.md) records supported
units, mod conversion, current-only records and exact retry/SAVE boundaries.

Implementation and focused verification are complete within this resource scope. Changes remain
uncommitted. The concurrent attribute, poison/disease and real exhaustion owners
have separate evidence; their results are not implied by this ledger.

## Implementation

- Explicit health/fatigue/magicka models, typed single fatigue conversion, actual
  current-pool loss/gain, periodic pool sources and native phase validation.
- Ordered same-pool transfer with living receiver preflight/recheck, actual target
  loss budget, capacity discard, safe declared integer ratio and exact retry of
  target settlement/receiver acknowledgement. No completed receipt history.
- Native authored resource effects/spells/costs through ordinary casting and
  projectile contact. Magicka transfer is a supported authored extension, without
  a claimed vanilla/starter variant.
- Current resource consequences hand off to the real CHAR exhaustion owner.
  NPC fatigue depletion rejects explicitly under the user's chosen baseline.
- Focused fixture `magic-resource-v1` and launcher `verify_magic_resource.ps1`.
  The shared casting laboratory now uses CHAR's authoritative pool unit instead
  of hardcoding points, which previously rejected fatigue setup silently.

## Development evidence

These early runs occurred while other assigned owners edited shared source.
The launcher hashes the complete current scripts/content and correctly rejects
freshness drift; passing runtime assertions below are development evidence only.

| Run suffix | Course | Runtime result | Qualification |
| --- | --- | --- | --- |
| `b14bb620e9504523a2c805ca3a217b76` | headless basic | PASS38 | Concurrent shared source; superseded by the final basic course below |
| `d7500936e012401aaa0eed0a48456d34` | headless transfer | PASS40 | Guard caught attribute companion edit |
| `da424df9d9fd45e5b04a2e756e3a377b` | headless periodic | PASS27 | Guard caught CHAR owner edit |
| `dd6bd861edee407bad863a41572e2bb0` | extended transfer | 62/63 | Fixture expected `ok` for normal NPC cancellation, whose owner returns explicit `kind:cancelled`; receiver retirement/product outcomes passed; expectation repaired |
| `5d3f1191139e4c0198c8bc4c48ec90f2` | headless mod | PASS19 | Guard caught concurrent physical-settlement edit |
| `5569459f3c754521a68352736e4a720c` | headless invalid | PASS3 | Source-exact at execution; final freeze identity recorded separately |
| `dd29a6c93684460fbabbcc0225587963` | headless transfer | PASS75 | Source-exact at execution; later pure attribute-AI seam changed shared receiver, requiring final freeze rerun |

The first basic development attempt exposed fixture setup assumptions rather than
product unit errors: fatigue laboratory requests used the wrong unit, and the
fixture assumed magicka30 despite the actual Explorer maximum25. Both expectations
now use authoritative CHAR projections. No failed/interrupted or freshness-drift
run counts as a final passing check.

The first native attempt (`883c8a33…`) and a transfer preparation attempt
(`9d14d91a…`) stopped at DATA's ordinary population capability gate after the
concurrent poison integration enabled a real rat payload. The responsible shared
population/scenario guard was subsequently repaired by the integration owner to
admit its qualified condition payload. Neither attempt reached resource mutation
and neither is counted as a passing native/transfer result.

## Mod support review

Reviewed resource extension points from discovery, complete adapter publication,
provider/school references and detached content-ticket queries to real CHAR
intake, paired conversion and native periodic sources. Focused valid loose unit
override, package ratio override and invalid unit candidate are maintained; final
source-frozen results will be added here. Unsupported pool/unit pairs, immediate
duration, implicit transfer conversion and arbitrary callbacks reject rather than
executing a fallback. Linked/custom cross-pool profiles are not claimed supported.
Review found a missing converted-fatigue bound in the shared periodic native
validator: raw power inside the ordinary magnitude domain could exceed CHAR after
conversion. The timed owner now validates both converted context bound and power;
the resource periodic fixture maintains the corresponding corrupted-capture case.

The real NPC lethal-transfer reproduction (`dba3c946…`) confirmed another defect:
player health 3 saturated to 0 and CORE became dead, but the pair attempted a new
NPC heal 3 and remained at `gain-intake`, correctly rejected by CHAR's terminal
boundary. The authorized repair ends new receiver gain at confirmed session death,
preserves actual target loss/death and reports explicit zero-gain
`session-terminal`. Its maintained `terminal` course checks release of the current
MAGIC tree and target receipt. An earlier fixture-only parse failure (`ca73a674…`)
reached no gameplay; the owned engine was stopped, function placement corrected,
and check-only passed before the actual reproduction.

The first repaired terminal run (`55077727…`) passed all 16 runtime assertions but
failed launcher shutdown checks because the fixture skipped ordinary Return to
Title for dead sessions. The fixture now follows the real stock return path for
any remaining session, matching the exhaustion course; shutdown resource errors
are not filtered or counted as success. The corrected terminal course then passed
all 17 assertions with source-exact guard and clean shutdown (`d470c159…`).

## Focused verification

Fixture `magic-resource-v1`; engine Godot 4.7.2 Windows. Reproduction:
`main_project/tools/verify_magic_resource.ps1 -Mode headless|rendered -Stage <course>`.
Each GUID root contains fixture/source identity, engine/native/classic hashes,
owned-child exit proof, result and logs. The native course starts an independent
fresh reader using the writer's preserved storage; a passing writer is required
before that child starts. The known root-certificate-store platform message is
excluded by the maintained runner; script/runtime/shutdown errors remain fatal.

| Course | Assertions | Exact report | Freshness |
| --- | --- | --- | --- |
| Headless basic + actual NPC recovery | 60 | [`headless-17c3611641a841fa99cd23c28e5c8406`](../../../main_project/tests/.runs/magic-resource-headless-17c3611641a841fa99cd23c28e5c8406/basic-result.json) | execution-exact |
| Rendered basic + stock fatigue details | 61 | [`rendered-04055acb814748c698db53aec8cf4299`](../../../main_project/tests/.runs/magic-resource-rendered-04055acb814748c698db53aec8cf4299/basic-result.json) | execution-exact |
| Headless transfer/retry/receiver retirement | 75 | [`headless-298fa62e1557468da7b8fe75f0d8d3a7`](../../../main_project/tests/.runs/magic-resource-headless-298fa62e1557468da7b8fe75f0d8d3a7/transfer-result.json) | bounded reuse after unrelated owner deltas |
| Headless periodic both pools/regen/DOT/native bound | 42 | [`headless-558078242e4d43f2b2f913f6cc936f7b`](../../../main_project/tests/.runs/magic-resource-headless-558078242e4d43f2b2f913f6cc936f7b/periodic-result.json) | bounded reuse after unrelated owner deltas |
| Headless terminal player-death transfer | 17 | [`headless-d470c1595d3b4c6f9ef9752fc064963d`](../../../main_project/tests/.runs/magic-resource-headless-d470c1595d3b4c6f9ef9752fc064963d/terminal-result.json) | bounded reuse after unrelated owner deltas |
| Headless mod units/ratio/overkill | 27 | [`headless-e0024b83dfdd4dc287a218d14d9c5569`](../../../main_project/tests/.runs/magic-resource-headless-e0024b83dfdd4dc287a218d14d9c5569/mod-result.json) | execution-exact |
| Native writer/reload | 32 | [`headless-e4643037890e4641b61ee3c4aec96f55`](../../../main_project/tests/.runs/magic-resource-headless-e4643037890e4641b61ee3c4aec96f55/native-result.json) | execution-exact |
| Fresh-process native reader | 15 | [`headless-e4643037890e4641b61ee3c4aec96f55`](../../../main_project/tests/.runs/magic-resource-headless-e4643037890e4641b61ee3c4aec96f55/native-reader-result.json) | scoped reuse; global guard caught condition-only unit normalization |
| Invalid unit/atomic publication | 3 | [`headless-5569459f3c754521a68352736e4a720c`](../../../main_project/tests/.runs/magic-resource-headless-5569459f3c754521a68352736e4a720c/invalid-result.json) | unchanged resource-rule hashes verified |

The actual stock pause -> Vitals and effects handler opens the details. The fresh
rendered capture was reviewed: fatigue displays 100/100, magicka 17/25, with no
rejection overlay. One-internal fatigue displays exactly 0.015625 in the actual
control; CHAR current 1 and internal bar ratio remain unchanged. Initial corrected
text tests exposed `String.num`'s retained `.0` on whole values; trimming only that
suffix fixed the two failures, followed by independent PASS 60/PASS 61.

[Reviewed current pool capture](../../../main_project/tests/.runs/magic-resource-rendered-04055acb814748c698db53aec8cf4299/resource-pool-details.png).
The older render 54 (`17bcd5c9…`) is historical, with a known rejection overlay;
it does not qualify the subsequently repaired unit text. The first new rendered
attempt (`06ff3c55…`) stopped before entry at the new condition validator's shipped
pool-descriptor flags. That owner corrected 27 descriptors to canonical healable
pool state, with amounts/timing unchanged. It is not counted as a pass.

## Bounded evidence reuse

All execution-exact reports passed their full source/classic hash guards at
execution. The fresh reader passed all 15 runtime assertions, clean shutdown and
all actual restore/pulse checks, but its global guard correctly caught the
concurrent `conditions.gd` request-unit normalization. Its snapshot had no
conditions. The exact delta maps descriptor `internal-sixty-fourths` to CHAR
`internal-64`, without numeric conversion; no empty-condition/native path changed.
The integration owner explicitly accepted writer 32/reader 15 scoped reuse, avoiding
another full native replay solely for that unrelated change.

Transfer 75, periodic 42 and terminal 17 remain evidence for their unchanged typed
resource branches. Later deltas were the read-only fatigue text/projection,
attribute source envelopes, condition-only admission/lifetime and protected
exhaustion-hour pause handling. These courses used no attribute penalties,
condition instances or protected collapse episode. New basic 60/render 61/mod 27 and
native 32/reader 15 independently exercise current shared startup and resource
consumers. Invalid-unit reuse independently compared current resource schema,
unit helper and all immediate resource content hashes; all five are unchanged.
`magic-resource-dev/reuse-scope.json` and `functional-reports.json` record those
checks, report hashes and scope. No failed global guard is silently called exact.

Final integration deltas also classify only poison/disease condition exposures
under the compound poison ward (`family == condition`, exposure action and typed
save kind), preserving ordinary resource `spell.element`; and permit only an
assigned physical-contact continuation after fatigue handoff. No resource,
paired-transfer or timed-pulse path changed. The integration owner explicitly
accepted this additional bounded reuse; unrelated functional suites are not
counted as new resource checks.

After the exclusive run, the timed owner added only pure
`modifier_consequence_context(request)` attribution for a current numeric source
that actually depletes fatigue. CHAR exhaustion alone invokes that projection.
It adds no source fields, publication, casting, periodic/native changes or retained
state, and the measured resource query path does not invoke it. This final
attribution-only delta preserves the stated resource/performance reuse scope.

The first final sequence was deliberately stopped after periodic while the
integration owner repaired protected exhaustion's focus/UI pause handling.
Auto-next mod child PID13552 (`278a5b36…`) was stopped, the fail-fast launcher exited,
and no native child started. That incomplete mod run is not a pass. The later
final mod/native results above replace it.

## Focused performance gate

The exclusive `-Stage mod -Performance` course passed 29 assertions with a full
execution-time source/classic guard. Root and both other owners confirmed all
functional engines idle and held further launches. The complete current adapter
and classic catalog was published normally, then 1000 actual resource
compatibility queries took **116,764 microseconds**. DATA index builds stayed 1;
the query loop changed no gameplay RNG. This measures the current cached point
query path, not a whole-project throughput budget or broad performance sweep.

Report: `magic-resource-headless-c790e0864f684c25a7f3d96acd0844db/mod-result.json`;
SHA-256 `5C6F100D3440499831D3735515BEEEA5D66F35F2382A083D9BF3EF7039AC7F64`.
All held owners were notified immediately after the child exited. Ordinary
functional mod checks left performance measurement off.

## Artifact retention

First cleanup batch completed for 22 exact inactive owned roots. Native PowerShell
path containment/no-reparse checks, owned exited-child proofs (including safe PID
reuse checks), a written plan and verified archives guarded deletion. Independent
verification checked 445 archived input members and 173 retained evidence hashes;
451 disposable files /2,066,466 logical bytes were removed. Retained snapshot:
217 files /2,382,151 logical bytes /2,639,680 allocated unique bytes, excluding the
small audit directory. No copied game build or export was created or retained.
Original failures, compact reports/logs, identities, reviewed image and all unique
mod/settings/native inputs remain at their paths or in verified input ZIPs.

The exact plan, receipts and independent check live under
`main_project/tests/.runs/magic-resource-dev/`. Other agents' roots, real player
storage, source/classic/reference data and installed tools were excluded. Later
final functional/performance roots receive their separate cleanup batch after
owned engines exit; no active root is admitted to the first batch.

Second batch compacted 6 additional exact exited roots, including actual native
writer/reader storage. It verified 143 archived input members and 57 retained
evidence hashes, removing 155 disposable files / 2,166,496 logical bytes. Its
snapshot retains 69 files / 799,807 logical bytes / 859,336 allocated unique bytes.
See `main_project/tests/.runs/magic-resource-final-dev/` for its separate plan,
receipts and independent verification. Combined through this batch: 28 roots,
588 archive members, 230 retained hashes and 606 removed files / 4,232,962 gross
logical bytes; zero full builds retained. The native input ZIP preserves the
original writer snapshot and settings for review/reproduction.

The final exclusive performance root was separately compacted after its owned
child exited: 26 archive members and 8 retained hashes verified, 26 disposable
files / 71,404 logical bytes removed. Its plan/receipts/check are under
`magic-resource-perf-dev/`. Across all three exact batches: **29 roots, 614 archived
input members, 238 retained evidence hashes, 632 disposable files / 4,304,366 gross
logical bytes removed**. Combined retained snapshot is 296 files / 3,292,815 logical
bytes / 3,622,904 allocated unique bytes, excluding small audit directories.
All expected disposable payload paths are absent; zero full builds remain.

## Readiness and deferred gates

Resource implementation, focused functional checks, exclusive point measurement
and own-root cleanup above are complete. Real exhaustion, condition and attribute
courses belong to their assigned owners and are not counted as resource
assertions here. The integration ledger links those separate obligations.

Comprehensive feature/project checkpoints, broad regressions/performance sweeps,
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**. This increment does not complete IMP-034,
IMP-058, MAGIC-017/018/019 or a milestone by itself. No changes were committed.

End: **09:53:40 EST** (2026-12-10 14:53:40 UTC). Elapsed: 1h 29m 45s.
