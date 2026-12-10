# Magical traversal and Recall delivery / mod review

Scope: the issued remaining-spells handoff, limited here to Slow Fall,
Levitation, Water Walking, Water Breathing and Recall. Base HEAD
`31ef7f81242971e9d281bd774fec167d38fd91a4`; all changes remain uncommitted.
Engine: Godot4.7.2 official `ed1daf0bf001b61586d9930840f2f1394092c079`.
See [owner contract](../MAGIC_TRAVERSAL_RECALL_CONTRACT.md) and the
[combined family ledger](MAGIC-UTILITY-MOVEMENT-2026-12-10.md).

## Implementation and per-family limits

| Family | Current implementation | Readiness limit |
| --- | --- | --- |
| Slow Fall | Real paid timed cast, source-aware current air traits, capped real capsule descent and damaging-fall protection | NPC traversal adapter unavailable |
| Levitation | Real paid timed sources; max-speed projection, single MOVE body, normalized camera-relative/world-up/down intent, fresh vertical input, collision, hover and final-source support/fall transition | NPC spell-driven locomotion adapter unavailable |
| Water Walking | Real paid source; ordinary swim formula replaced by standing Walk through real swimming motor | Qualified depth-enabled LOC columns; exterior surface-only water remains a separate provider |
| Water Breathing | Real paid source; CHAR breath protection and genuine last-source underwater transition, overlap and native continuity | Real water/breath evidence is maintained by the combined assignment's water course |
| Recall | Real paid stock picker, cancellation/stale tokens, validated current anchor replacement, blocked/successful local placement, default consumption and reusable mod policy, native anchor participant | Full cross-location WORLD/LOC reconstruction remains unavailable; same-location delivery is not full approved Recall |

Movement DATA is `move.traversal:policy/player`, with explicit replaceable
swim capsule/eye, entry/exit thresholds, receiving-depth proof, skill formula
and cap. MAGIC sources remain current owner facts, released at expiry/removal.
No completed-cast/action history or cumulative dedup set was added. Anchor and
unfinished choice lifetimes, consumer obligations and release conditions are
listed in the owner contract. MOVE native schema is `movement-native-v5`;
Recall is `magic-recall-native-v1`. No old-history migration was added.

## Targeted evidence

All run paths below are relative to `main_project/tests/.runs/`. Reports retain
input hashes, complete disposable mod inputs and precise classic/engine identity.
The launchers use isolated storage. Logical input was simulated through stock
action controls; physical keyboard/controller hardware is not qualified.

| Command / report | Result | Freshness / scope |
| --- | --- | --- |
| `verify_magic_traversal.ps1 -Mode headless -Stage basic`; `magic-traversal-headless-304d713847a445e4aeabc8c1c75f5f0f` | PASS45 | Source-exact at that iteration; paid flight, hover, ascent, source removal, Slow Fall, custom package/loose speed. Subsequent water/Recall repairs require their newer focused evidence below |
| `verify_magic_traversal.ps1 -Mode headless -Stage native`; `magic-traversal-headless-68733af3f05a4d75985f85f42a9ccd90` | PASS39 | Full actual native flight save/load; exact source checks passed. Sources, physical history/position, current pools and restored real hover retained without replay |
| `verify_magic_traversal.ps1 -Mode headless -Stage invalid`; `magic-traversal-headless-b8289196612e4717847a6cb96cfe6c26` | PASS1 | Whole invalid custom negative-speed candidate rejected before entry; source checks passed |
| Earlier Recall `magic-traversal-headless-45638d800e154429801822db15da9a0c` | Runtime PASS93, launcher freshness rejected | Concurrent `enemy_attacks.gd` change; not counted as current source-exact qualification |
| Earlier native `magic-traversal-headless-d0b69e91502645b9845f197eb4bf58c3` | Runtime PASS39, launcher freshness rejected | Concurrent Recall prose edit; superseded by the source-exact native result |
| First rendered Recall `magic-traversal-rendered-0fa415058eb648d9bef437286d7d8119` | Failed final anchor snapshot; real casting/choice/movement/arrival cases passed | Maintained regression exposed NPC cached observation timestamp validation against the wrong owner's clock; compact failure retained and superseded by final143/146 results |
| `verify_magic_traversal.ps1 -Mode headless -Stage recall`; `magic-traversal-headless-9c6a6d713d7144ce9b0289acfa6cf5fc` | PASS143 | Final source-exact full paid choice/local placement course: interruption/cancellation, stale and out-of-phase calls, blocked placement retaining anchor/payment, default consumption, reusable custom policy, exact native anchor save/load, corrupted sensing-clock rejection and no partial mutation |
| `verify_magic_traversal.ps1 -Mode rendered -Stage recall`; `magic-traversal-rendered-b6ed7e76cf674edfbf3a5d1f92e62b03` | Runtime PASS146; scoped freshness verified | Global launcher guard honestly rejected one concurrent absorption-zero-value guard change. `scoped-freshness.json` independently verifies every other input hash is unchanged and reconstructs the exact previous changed file by removing only that guard. This non-Destruction course never executes that changed interception branch; affected Recall/movement/UI inputs are unchanged |

The final headless143 and scoped-fresh rendered146 results close the original
anchor-snapshot failure after correcting the clock owner and canonicalizing
accepted anchor numbers before publication. Both final rendered captures were
visually reviewed: actual hovering view/HUD and exclusive paid Recall modal with
Set Anchor, Teleport and Cancel. Unrelated debug shell controls no longer appear
inside the modal. Current water courses, including real swim-to-dry Recall shape
reconciliation, are recorded in the combined assignment ledger. No unavailable
check is counted as passing. The benign engine root-certificate-store diagnostic is
recorded by the maintained launchers; no GDScript error is accepted.

## Mod support review and repairs

The review followed `.agents/skills/review-mod-support/SKILL.md`, with repairs
authorized by the handoff. Shipped effect IDs, package-added `review-flight`
and `review-return`, and loose overrides are traced through DATA publication,
real paid casts, current source projection, physical behavior and native
compatibility. Custom flight speed3 reaches the motor; overlapping source
selection chooses the current maximum. The reusable Recall alternative declares
`consume:false` and preserves its current anchor after real arrival. Required
profile fingerprint changes reject native input before mutation.

Repairs identified at actual boundaries:

- Binary timed strength was insufficient for modded `strongest` traversal:
  source comparison now uses Levitation speed and inverse Slow Fall cap, with
  stable source order ties. The shared timed owner preserves suppressed sources.
- Genuine water entry requires checked receiving depth rather than merely
  shrinking a capsule over shallow ground. Per-fragment actual water exit stops
  swimming motion and hands off to valid land/fall state. Fast descending air
  fragments observe sufficiently deep receiving pools before later floor impact.
- Recall placement requires exact current paid-owner arrival attestation;
  owner object identity plus pause alone cannot authorize a fabricated pose.
  Reentrant choice input and retired scoped callbacks are rejected.
- Arrival selects the current destination-appropriate capsule/mode. A swim
  departure cannot carry its temporary swim posture into a dry destination.
- Actual post-Recall native capture exposed a sensing/MOVE timestamp-domain
  mismatch in cached NPC decision preparation; the combined owner repair and
  maintained Recall/water-native regression evidence close this boundary.
  A future cached observation beyond the saved sensing clock is still rejected;
  clocks and NPC memory are not reset to pass capture.

No new trusted/restricted script privilege was added. DATA profiles select
qualified policies; arbitrary motor, attached-anchor, cross-world reconstruction
and NPC player-motor callbacks are not exposed as unsupported capabilities.

## Artifact cleanup

After all thirteen exact owned launchers returned and no owned debugging/review
process remained, the recorded literal-path cleanup removed12 reproducible
D3D12 shader-cache files /1,636,480 logical bytes from the two closed rendered
roots. Exact containment and no-reparse checks protected the roots.412 original
evidence/input files were independently rehashed after removal; no evidence or
unique mod/native/settings input changed. Subsequent `scoped-freshness.json` is
retained beside the final rendered report. No full copied project, executable,
export, DLL or dependency build was created/retained by these courses. Empty cache
directories contain no logical payload. Allocated-space savings are not claimed.

See `main_project/tests/.runs/traversal-dev/{cleanup-plan,cleanup-verification}.json`
and its exact owned-root script. All source/reference/classic/external data,
unrelated roots and currently active jobs were outside the removal scope.

## Deferred gates

Full cross-location Recall requires real stable destination preparation that
preserves current enemies/loot and commits placement through readiness gates.
No unrelated travel/transport implementation or fallback destination was added.
NPC magical traversal/breath/Recall adapters remain explicit unavailable scopes;
such incoming traversal is inapplicable before defense/RNG/source admission.
External surface-only water and full parent/milestone acceptance remain open.
Comprehensive regression/stress/platform/corpus checkpoints and Windows exports
remain deferred, awaiting explicit instruction and authorization.
