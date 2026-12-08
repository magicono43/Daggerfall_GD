# PH-07/08 P2 — focused flight mod-support review

Scope: interfaces introduced for dry ordinary flight, original fixed/random
population sources, doorway clearance, voice/remains and current-state native
links. This is the requested bounded review, not a broad mod/SAVE matrix.
See [execution evidence](PH-07-P2-2026-12-07.md) and the
[DFU trace](PH-07-P2-DFU-TRACE-2026-12-07.md). User review remains open.

## Definition and consumer paths

| Interface | Stable identity / override path | Validation and required consumers |
| --- | --- | --- |
| Body / ordinary archetype | `npc.archetypes:catalog`, bat/body/loadout IDs; fixed declarations keep layout/placement/record identity | General flying body/dry medium/air-profile consistency, full population candidate closure; CHAR/NPC/MOVE/COMBAT/CORPSE consume resolved values |
| Flight tuning | `npc.movement:profiles`; `flying-melee` is replaceable, not a runtime bat exception | `flight.vertical_step` .05..1 m, `vertical_probes` 1..8, product <=4 m; air only, complete block; NPC plans <=3 legs /8 m total and MOVE sweeps unchanged full shape |
| Initial source height | `layout.inputs` source `support.flying_centre_y`, -2..2 m, default zero | Native centre offset, exact source guards/required semantics and bounded swept alternatives; WORLD construction and MOVE |
| Random flight selection | Explicit authored `flight-review-population` | Every weighted candidate qualifies before any draw; no filter or reroll. Stock `ground-melee-baseline` remains 4/3/2 rat/thief/orc |
| Door capabilities / body size | Independent movement opening/bashing and body dimensions | Stock false/false; LOC rechecks requester/current capability. Full-volume collision decides passage. An oversized authored body may correctly stay blocked |
| Art and voice | `av.enemy-visuals:catalog` profile, optional complete `audio` block | Resolved local-audio profile and compatible media exports; AV/current cue edges, Voices preference; no gameplay sensing or RNG |
| Remains | `combat.corpses:profiles` and corpse visual profile | Replaceable bounded drop <=16 m and complete policy; MOVE actual downward geometry, CORPSE/ITEM current recovery/custody |
| Native joins | Locked definitions plus original actor/source/body/profile references | Same current body/air mode/profile, staged occupancy and actual geometry; transient routes rebuild, no respawn/grant/death replay |

Installed `flight.review` copies the existing two-block fixture under its own
namespace. The same original random record in two placed blocks resolves distinct
source IDs and two real bats. Installed body 1.8/.42 and speed2.8/flight .3x8 are
overridden by captured loose 1.7/.44 and speed3.6/flight .5x4. A later disk speed7
edit cannot change the locked live profile; the original captured input is
restored on disk for independent cold continuation. No stock source is moved or
made optional to fit these bodies. One explicitly disabled landing remains a
declared disposition; five required residents commit.

Negative publication probes cover a swimming-body/air-policy mismatch, ground
profile on a flying body, missing complete flight policy, missing candidate and
an undrawn low-weight archetype with valid standalone data but no population art
capability. All must reject atomically with no active DATA/constructed actors.
An early negative fixture mistakenly used the already-qualified `course-monster`;
accepting it was correct and the fixture was replaced, not production tightened
to reject valid content. Captured loose precedence is removed explicitly for the
missing-flight replacement probe so it cannot repair that invalid input.

The first mod cold fixture had deliberately entered with the shared test's
"run without saving profile edits" choice. Its next process correctly had an
empty enabled profile and rejected the missing layout before replacement. The
maintained flight writer now saves the configured profile through MOD before
publication; independent cold restore uses that persisted configuration. This
repairs fixture setup, not production's requirement to enable installed content.

## Repairs and lifetime findings

**Repaired portability finding:** The configured cold run exposed WORLD hashing
the complete random population-profile record, including absolute package roots
and per-publication tokens. Identical content in another isolated directory
therefore failed before replacement. DATA now exposes its existing durable source
policy as a one-record persistence projection; WORLD fingerprints identity/value,
stable winner/field/contributor provider/file/version. All original diagnostic
provenance remains available. A focused unit checks root/token independence,
detachment, unchanged source diagnostics and rejection of changed values/field
precedence. Final mod/native generations are rebuilt for this guard; older whole-
diagnostic-record guards intentionally reject without migration.

The source/root inspection found and repaired the formerly ground-only population,
placement, movement-context, physical/native body and corpse gates. Layout closure
now explicitly depends on `npc.movement`. Flying body/profile/media consistency is
checked at general archetype references and population closure. The original
header issue uses a reusable full-capsule vertical/crossing plan; the pitched
lateral-detour defect was corrected at the shared movement boundary.

Current MOVE capsules supplement LOC closing occupancy, preserving approved
ordinary moving/open-door rules. Current route work releases when fulfilled or
invalidated and is omitted from SAVE. AV retains only current cue edges/countdown.
No cumulative action/roll/door authorization log, permanent receipt set, alternate
motor or source-specific shrink/teleport path was introduced.

The first rendered corpse continuation exposed a SAVE origin check still using
the old sole formula after flying settlement began at the actual actor centre.
The native validator now checks the same origin and captured shape. The real
floor-contacting flying death and actually unsupported death remain separate
maintained cases, preventing this mismatch from hiding behind one happy pose.

The scoped findings above are repaired. Final installed/loose writer75 and cold
reader58, atomic rejection17, oversized282 and durable-record unit7 checks passed;
exact roots and final native pairs are in the execution ledger. No broad mod readiness,
disease support, arbitrary swimming/casting, old-save migration, whole-task or
milestone acceptance is claimed. Comprehensive/export gates await explicit user
instruction and authorization.
