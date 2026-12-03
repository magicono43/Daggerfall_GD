# Combat and physical-impact simplification

Started **2026-12-02 19:46:36 EST (UTC−05:00)** at clean HEAD
`18d5da8578cb805a8b100a50a26018f8340a87e7`. User-authorized continuation
of the ordinary-activity simplification: keep records only while they serve an
unfinished purpose, preserve missed-attack feedback, no permanent action history,
checkpoint/hash chain or old-save compatibility. Combat/physical impacts and their
direct consumers are included. Targeted checks only; comprehensive checks and all
exports remain deferred awaiting explicit authorization. Changes remain uncommitted.

Uses the `implement-increment` skill. Initial worktree was clean; the prior ordinary
activity delivery is the prerequisite. Component/parent approval history stands;
this is a focused follow-up, not P3/M2 acceptance.

## Implemented scope

- Player and enemy timelines keep current attacks through their contact/animation
  obligations; completed entries are forgotten. Misses still publish their existing
  settled events and AV consumes current swing presentation.
- CHAR forgets completed cost/practice entries, with exhausting attacks retained
  only through unresolved exhaustion. Acknowledged health changes have a checked
  consumer release. Successful prevention receipts are released after continuation;
  confirmed death retains a small identity/attribution fact, not evaluation history.
- COMBAT releases coordinated contact work only after its producer accepts the
  result. CHAR, ITEM wear, NPC impulse and effect-provider receipts release before
  issued requests lose their authority. Failed release preserves retryable work.
- NPC hostility remains current actor-pair state. It no longer depends on retaining
  an old attack ledger. Active knockback survives delivery receipt removal.
- Landings have no completed-outcome collection. Crushing keeps only a prevented
  crush awaiting safe collision recovery, then forgets it. AV playback and current
  physical state remain independent of processing-record retention.
- Intentional native format break: CHAR v3, MOVE v3, combat v2. No migration.

## Targeted development evidence

Every launcher root below is inside `main_project/tests/.runs/` and retains its
exact source/engine/fixture identity, logs and isolated disposable storage.

| Selection | Result and source limits |
| --- | --- |
| Physical settlement parse | Godot 4.7.2 check-only passed |
| Initial real M2 selection | `m2-persistence-headless-813b9b1a17f040e8957a7b8b54284f69`: save rejected because the previous native validator incorrectly required zero remaining cooldown when an enemy has no active attack. Corrected to allow retained current cooldown without an attack history |
| Real M2 writer / separate cold reader | `m2-persistence-headless-7ca39570df314a8bb00a81504d334aab`: **77 /53 PASS**, before later delivery cleanup/compact death/provider changes |
| New controlled owner course parse | `physical-review-42ab7fcb892c438b8e6b6bde5625bc70`: fixed an explicitly typed test variable before execution |
| New owner course development | `physical-review-e03c7ca20edc4291adeda36d9e35df8b`: real hits and lost-ack recovery passed; miss loop stopped at 570 when its test refill used an ineligible MAGIC `fill` action. Replaced with an eligible owner `recover` request; no production restriction was weakened |

Controlled providers are explicitly labelled; no physical-device or whole-game
constant-memory/save-size claim follows from these focused tests.

## Completed implementation details

Required phase/prevention providers now release their delivery receipts through
explicit idempotent callbacks. Release failure/malformed acknowledgement retains
the coordinating work. Scope checks fence callbacks that retire their session.
CHAR's native boundary rejects unconsumed vital/lethal delivery; complete records
are not quietly serialized to work around a missing acknowledgement.

New physical/player native formats omit history fields completely. Removed
completed numeric replay validation and past cross-owner request associations;
current configuration, locked definitions, cadence, poses and actor links still
validate. Enemy native validation accepts current cooldown/cadence with no attack
history. No old format migration was added. Current live effects/cooldowns/death/
hostility are still actual owner state, not reconstructed by replaying attacks.

Permanent NPC cancellation/defeat retires its cadence/local retaliation once
current delivery finishes. Ordinary residency semantics are preserved. Wear release
also removes the auxiliary per-item selection index while keeping the unit's real
condition/provenance/equipment state. Confirmed death reduces to a small identity/
attribution fact. Final-strike exhaustion keeps its necessary episode until actual
resolution/acknowledgement and then drops the depletion, strike and prevention work.

## Expanded focused evidence

All counts below are actual assertions. Earlier passing roots remain evidence for
their recorded source, not blanket passes for subsequent changes.

| Selection | Actual result |
| --- | --- |
| Initial new owner course | `physical-review-2cfe6cf45e7d49fcb6f7e219e72bdd5d`: **303 headless PASS**, 4,200 real missed strikes with controlled restrictions/armor and real combat/CHAR/ITEM/CORE/RULE/RNG/geometry. Miss-loop observation **39.695 s** including fixture construction/projections; no speedup or budget claim |
| Expanded owner course | `physical-review-1b496054a43e4d98a4085cf91a6d38f6`: **369 headless PASS**; `physical-review-77ddce0b46d749dc98590f437db80522`: **401 headless PASS**, adding multi-targets, pending/malformed effect release, final exhaustion, confirmed death and retirement |
| New native/current feedback course | `physical-review-664f9a5b55814678997d39adcbec515d`: **408 headless PASS**, including actual miss playback-node creation, deduplication and independent gameplay RNG |
| Rendered owner course | `physical-review-1fa0d56aa6f74cd4a92bb02068c28a37`: **427 PASS**; `physical-review-cb4e21de63d4485ca18cfb3e0e9f6efe`: **429 PASS**, including required-AV recovery diagnostics and permanent actor cleanup |
| Final headless owner course | `physical-review-ee4011f0b00d4f519ccd19c94588ae99`: **447 PASS**, additionally proving a genuine weapon break preserves primary damage, skips the later cleave target, leaves the actual broken/unequipped unit, and removes wear/selection/episode delivery records |
| Initial physical impact course | `physical-review-9d1f0fa94c774bed89bad9d827d21d18`: **62 headless PASS**, six real jumps/landings, 4,200 assigned-distance landing obligations, and actual controlled-mechanism crush/prevention/safe clearance |
| Confirmed-death impact course | `physical-review-7e748dfc586b4b7096cf85d77598108a`: **61 headless PASS**, adding damaging-landing failure/retry, obsolete-request rejection and real compression death with compact terminal fact |
| New native real M2 writer/cold reader | `m2-persistence-headless-1bed5110fe524a558f7cc5e8a8141182`: **91 /53 PASS**, actual stock entry/movement/jump/fists/living opponent, new saves, independent process load and repeated save/load/input reset. Source precedes final AV/retirement/ITEM-index refinements; their direct owner checks are listed separately |

The impact repetition supplies explicit assigned distances through the real
landing/CHAR settlement boundary; it is **not** 4,200 physical flights. The six
jumps and the compression/crouch/clearance course use real physics and input, with
controlled TIME/traits/mechanism/prevention facts. Counts do not qualify any
unrelated suite, full corpus, absent real MAGIC/prevention family or exports.

Reviewed rendered `transient-miss-feedback.png` in the 429-assertion root: actual
weapon presentation/HUD in the controlled owner course; its development overlay
is not a stock dungeon UX qualification. Audio checks observe actual playback
nodes/selection deduplication, not physical-speaker listening.

Development-only failures: `physical-review-048e775018bf4179aec4ccf0a404e2d8`
fixed test extraction scope; `physical-review-88868832110b4476be0964baa4e1505d`
was stopped after a newly added crush callback fence used the wrong local name.
The uniquely owned engine was matched by executable/start time, then stopped;
the local was corrected and startup was check-only compiled before later runs.
Neither root is counted as passing. No gameplay assertion was weakened.

## Final delivery evidence

| Selection | Actual result |
| --- | --- |
| Rendered impacts/prevention | `physical-review-2aa3cbb62cda4c27a50eff4c44a87642`: **67 PASS**, actual jumps, assigned-distance boundary repetition, damaging landing failure/retry and prevented crush with real safe clearance; obsolete recovery is rejected after fulfilment |
| Stock rendered M2 writer/cold reader | `m2-persistence-rendered-92a5e60e807d4467ad9e20f933b62fd8`: **93 /58 PASS**, actual fresh new-format saves, independent process load, resumed autonomous cadence/player attack IDs/jump, repeated save/load/input reset and covered reconstruction frames |
| Final generic pool boundary | `physical-review-01b04f68ee794a65bbaee433302475fc`: **43 headless PASS**, three actual non-combat fatigue depletions with real CHAR prevention/recovery, acknowledgement/release, stale intake rejection, magicka notification release and final owner record validation |
| Diff hygiene | `git diff --check` passed |

The last focused pool correction drops a generic fatigue transition after actual
resolution/consumer acknowledgement, adjusting the current pending/resolved counts;
notification-only transitions also retire on release. It changes no attack math,
AV, geometry or native schema. It is directly qualified by the pool-only selector,
not a repeat of unrelated courses. Its first development run
`physical-review-fdcc9e1e6e544fa692c5b7e3e69e0824` correctly rejected unresolved
work and validated current state, but three assertions read a stale pre-recovery
record after owner publication. Fresh owner reads corrected those fixture assertions;
the expected zero remaining receipt/notification counts were preserved.

Reviewed stock `p3-cold-continued.png` in the final rendered M2 root: restored
Privateer's Hold geometry/log, fist and HUD. Also reviewed the controlled owner
miss-frame capture noted above. No new presentation defect was observed in those
views. Input is simulated through normal entry points; no physical-device/speaker
qualification is claimed. Existing audio is separate from hit bookkeeping, so
miss/swing playback does not need an indefinitely retained gameplay record.

## Cleanup and readiness

All owned processes returned. Compacted **20 exact owned inactive roots**, with
**270 isolated disposable files /4,223,475 logical bytes** removed in disjoint
batches: launchers **168 /2,586,330 bytes**, final cleanup **102 /1,637,145 bytes**.
Verified recovery archives preserve actual generations, mod/override fixtures and
failure inputs; reports, logs, exact source identities and reviewed captures remain.
Independent checks verified **257 retained/manual-archive entries** and **155
automatic-archive source entries**. Absolute workspace containment, no-reparse
checks and ordinary engine inactivity applied. Zero full copied projects/exports
were created or retained. See `main_project/tests/.runs/combat-impact-audit/`
(`cleanup-summary.json`, `final-verification.json`,
`automatic-cleanup-verification.json`). Small edit scripts remain in
`.runs/combat-simplification-dev/`; they contain no copied builds.

Metadata-only retention at cleanup: **19,592,739,574 logical bytes /160,058 files**.
Eight largest older consumers remain protected. No historical content audit,
unrelated deletion or allocated/free-space savings claim was made.

**Delivered for user review, uncommitted.** Current lifetime/owner interfaces and
affected task/readiness/contracts are updated. This is a targeted-verified follow-up,
not P3/M2/parent acceptance. Start a fresh M2 encounter for human review: try missed
swings, rat hits, interruption, jumps/landings and a settled Save/load. Current
health, practice, actual item state, hostility/cooldowns/effects and confirmed death
facts remain; completed processing records do not accumulate.

Old saves and history-based sustained-player courses are intentionally not migrated
or preserved/current-qualified. Real MAGIC/prevention/special-provider families,
P4 post-defeat native custody continuation, broader parent/milestone acceptance,
comprehensive regressions/corpus/performance/platform sweeps and Windows debug/
release exports remain open/deferred, awaiting their applicable explicit user scope
and authorization. No comprehensive checkpoint or export ran. Unrelated owner
ledgers are outside this scoped change; no whole-game constant-memory/save-size
claim is made.

Completed **2026-12-02 21:04:28 EST (UTC−05:00)**, **1 hour 17 minutes 52 seconds** elapsed.
