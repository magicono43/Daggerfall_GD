# Periodic health effects — implementation and review ledger

User assignment: regeneration and damage over time through real casting/shared
enemy hooks, followed by a mod-support review with repairs. Start:
2026-12-09 18:20:34 EST. Starting clean HEAD:
`5a44504d611534f9954f03d8b98deba5553e3a13`. Changes remain uncommitted.
Godot 4.7.2 `ed1daf0bf`; Windows, complete current adapters and pinned external
classic inputs, disposable fixture storage. See the
[owner contract](../MAGIC_PERIODIC_EFFECTS_CONTRACT.md).

## Implemented scope

Periodic health regeneration/damage uses the existing admitted, ordered casting
receiver, source-aware timed owner, typed CHAR intake/prevention/death, TIME,
HUD and shared enemy AI/API. Initial payload plus N−1 default shared-round pulses;
fresh captured-level magnitude and admission-time retained defense; source-local
extension/refresh, independent/replacement and strongest suppression; explicit
relative/gameplay clocks, intervals, fixed magnitude and simulated freeze. Native
v3 preserves current power/source/next phase without replay. PH adds Lesser
Regeneration and Lingering Flame; the Shaman receives corresponding spells.

The payload executor retains only outstanding assigned work. Each scheduler
dispatch processes at most one recipient/payload, preserving same-instant stable
ordering across passes. Rest/loiter stops on actual positive periodic health loss
or death at the actual timestamp. Timed changes do not recapture caster stats,
charge practice/payment again, or replay projectile/impact media on ticks.

## Focused implementation checks

Commands use `tools/verify_magic_periodic.ps1 -Mode … -Stage … -TimeoutSeconds 240`.
Each run records engine/source/classic/native-adapter hashes and checks runtime
freshness at completion. Root paths below are under `main_project/tests/.runs/`.
The launcher does not export or run a comprehensive checkpoint.

| Scope | Evidence / result | Freshness and limits |
| --- | --- | --- |
| Headless initial/ticks/expiry, inspection/pause, actual pools and release | `magic-timed-headless-0bf4ea66c4f34c30a671b7d6e0ebcdb4`, basic 39 passed | Initial implementation; launcher prefix corrected subsequently |
| Recasts, suppression/resume, intervals/fixed magnitude, gameplay conversion, simulated freeze/damage interruption | `magic-periodic-headless-868c84238152434e8a9b05bfa06430e0`, timing 143 passed | Final runtime inputs, including the actual-rest-only interruption guard and production teardown |
| Exact initial/tick intake/reaction/dispatch recovery, RNG and release | `magic-periodic-headless-ffe3745e35c1459e92a5596bd240a1f2`, retry 44 passed | Later changes do not alter the exercised retry phases; final identity audit records limits |
| Native writer/reload and independent fresh-process reader | `magic-periodic-headless-6e256df397e5452abd3909d89a936e24`, 43 +19 passed | v3 current state, captured power/next phase, safe rejection and no replay; later preparation guard does not change stored format |
| Lethal due timestamp, actual rest duration, CHAR release and normal teardown | `magic-periodic-headless-b5e61b08b3c34095bc3c99de5b268dce`, death 21 passed with `-VerboseEngine` | No ObjectDB/resource warning after production scope retirement |
| Real autonomous Shaman self-regeneration/offensive projectile, scheduled payloads, payment and caster disappearance | `magic-periodic-headless-c2c6788f531e4fb48ec866f4ddd78327`, NPC 24 passed | Headless confirms actual casting AV cues; audible playback is a separate rendered check |
| Stock spellbook/automatic self-cast, HUD hands/details, health, full-health excess and ordinary damage | `magic-periodic-rendered-67e929171dca4c9a9ff28f57b00f6b51`, basic 60 passed | D3D12 Intel UHD 630; reviewed hands/details captures. Logical queued input, not a physical-device acceptance claim |
| Actual enemy projectile, cast/impact audio submission and continued effects | `magic-periodic-rendered-a5ccb32e05f746ad8fbd967b4f1966ee`, NPC 48 passed | Reviewed caster/projectile capture; three release/two impact audio submissions, no presentation diagnostics. Submission is not human audible-quality acceptance |
| Full chronological elapsed accounting | `magic-periodic-headless-7f8c3b43044f4955b9615c31d6500d22`, elapsed 21 passed | One actual hour of loiter; 3,001 genuine regeneration payloads, 6,002 magnitude draws, one casting practice, zero retained health receipts. 2,855,106µs observed after entry on an uncontended engine; no invented performance budget |
| Existing immediate-health caller | `magic-health-headless-25db0f3d7f0d4bcb9aedafa54a199545`, basic 32 passed | Direct affected health/reaction integration, current runtime inputs |
| Existing continuous timed caller | `magic-timed-headless-e92a5483b9fd4e34b386ffaa90b54712`, basic 24 passed | Direct affected expiry/stat/recast integration, current runtime inputs |

Original failures remain evidence: `…d0c4c44e803a4e9685aba300cbe26c26`
had duplicate fixture timing/effect IDs; `…d8068234f3884e5b9169cffd77bacc23`
caught a real native serialization defect (new dictionary field used StringName
instead of String), repaired with explicit string-key publication and maintained
native-domain coverage. `…6cd6e68837c04ea8be68d9b0604b15db` and verbose
`…06ffec79adae43cf8133ade59951a8ff` passed death semantics but the new fixture
forcibly quit an active scope, bypassing production teardown and retaining
resources. Correcting the harness to exercise ordinary scope retirement removed
the warnings; no product leak repair is claimed for that harness error.
`…226375573a0e41d8bc2c05eb04587c03` inspected stock automatic casting before its
deferred handoff; the corrected fixture awaits that handoff.
`…9b8f66a71f80440499b7fbfc5d56d5df` left the fixture's simulation hold in place
while expecting audio submission; the corrected course supplies ordinary AV
frames without adding owner time/RNG. The earlier enemy capture faced away from
the flight; the final capture sets facing through the actual view owner.
`…ef9271047e124dfb89ca121a494700c9` correctly rejected an unaffordable long test
spell. The elapsed fixture now declares an affordable duration coefficient through
DATA while retaining normal minimum cost, payment and practice.

## Mod-support review

Completed the separately requested focused review using the review-mod-support
skill. Scope: first-party periodic data models/providers, discovery/publication,
dependent-package and captured loose precedence, stable identities, real consumers,
purpose/release, current native state and shared NPC hooks. No arbitrary new script
capability, zip-container sweep or comprehensive checkpoint is implied.

| Finding | Repair | Evidence |
| --- | --- | --- |
| F1 — A surviving NPC's accepted damage tick stalled after its original caster disappeared: health committed, then required retaliation rejected the absent actor | The real encounter outcome consumer preserves attribution and skips actor acquisition when the original source is absent/dead. It still validates the actual current MAGIC outcome | Reproduced in `magic-periodic-mod-headless-722f2b05a7e34168a33266d695797e6a`; repaired in `…088a02cac8fb4c8c9fc8ef798d424771`. Actual resident CHAR/casting/TIME/removal; only occlusion is controlled for this lifetime case |
| F2 — Native validation accepted inconsistent captured initial raw magnitude/comparison power, allowing fixed payload strength and strongest ordering to disagree | Shared magnitude math validates the captured envelope and the exact retained-percentage comparison strength before replacement | Same original failing course; repaired rejection plus current-format writer/fresh reader below |
| Inspection adjustment — Nonlethal periodic interruption must belong to its actual activity owner | The stop applies only to the actual qualified rest owner and its sleep/loiter reasons. Other activity policies are not inferred | Source-inspected boundary; real rest/damage timing remains a focused check. Travel/prison integration is not claimed |

Representative valid package adds new regeneration/damage aliases, shuffled
definition publication order, a custom relative clock, repeated authored
components and a real NPC assignment. Its dependent package overrides shipped
content; captured loose data wins with a 7,000ms clock, two-unit interval and fixed
magnitude. Recasts preserve independent component sources/power/phase, selective
removal preserves the sibling and the actual pulse uses the selected fixed mode
without new magnitude RNG. Foreign/unassigned pulse submission rejects. One
thousand point queries consume no RNG, change no source and rebuild no whole DATA
catalog, using the complete current adapters/catalog and two actual NPCs.

`tools/verify_magic_periodic_mod_support.ps1 -Mode headless`:

| Stage | Evidence / result | Limit |
| --- | --- | --- |
| basic | `magic-periodic-mod-headless-088a02cac8fb4c8c9fc8ef798d424771`, 55 passed | Actual publication/health/timing/source removal; collision-free controlled occlusion only for NPC-to-NPC lifetime isolation |
| invalid | `magic-periodic-mod-headless-9dd4ac21448c43daa84b60ec28a48689`, 3 passed | Invalid zero interval rejects the complete candidate, reports its validator and admits no session |
| native + native-reader | `magic-periodic-mod-headless-1aab81535cd540e3824812ade381fb0e`, 92 +19 passed | Actual aliases/current next phases/pools, source caster defeated through CHAR, real deferred remains completion, ordinary native writer/reload and independent fresh reader; no synthetic payload/cast |

Earlier review fixture preparation failures remain in the owned roots. The first
attempt exceeded the existing one-authored-opponent scenario boundary; the fixture
now uses ordinary population with two enabled, guarded original markers and explicit
disabled outcomes for the rest. Dormant actors initialize through the actual AI
binding before using their assigned learned spells. A premature native capture in
`…77d686b79f2242539e1d70be6549db9b` correctly rejected unfinished deferred remains;
the final writer waits for the real owner and keeps its death/source/corpse facts.
Coordinator cancellation alone is not claimed as a WORLD population save boundary.

Timing/native/payload models remain application-locked. Current data/provider
discovery and consent paths are unchanged; no loose data executes code or replaces
a reserved first-party provider. Unsupported recurring defenses, other pools,
old-profile migration and arbitrary callbacks remain explicit limits, not silent
fallbacks. Reused earlier evidence above is scoped to unchanged exercised behavior;
later changes are the narrow native/coordinator guards, fixture preparation and
timing provenance. No passing row is a blanket final-source or parent checkpoint.

## Deferred gates and readiness limits

Comprehensive feature/project qualification, broad regression/corpus/platform/
stress matrices and Windows debug/release exports are **deferred, awaiting
explicit user instruction and authorization**. Human gameplay/audio acceptance,
remaining MAGIC families/defenses/held sources, migration/old-profile conversion,
arbitrary due-owner MOVE reconciliation and parent IMP-033/034/058, PH-12/27/M3
gates remain open. This slice supports health only and admission-time retained
defenses; unsupported recurring saves, other pools and executable callbacks reject.

## Changed files and final audit

| Area | Changed files under `main_project/` unless stated otherwise |
| --- | --- |
| MAGIC | `scripts/magic/periodic_payload.gd`, `health_effects.gd`, `timed_effects.gd`, `timed_native.gd`, `definitions.gd` |
| DATA/session/TIME consumers | `scripts/data/timed_effect_rules.gd`, `npc_spellcasting.gd`; `scripts/session/m2_encounter_facts.gd`, `native_local_provider.gd`; `scripts/time/calendar_clock.gd` comment |
| Replaceable baseline | `content/magic/timed.json`, `timed_spells.json`, `timed_costs.json`, `README.md`; `content/npc/casters.json`, `spellcasting.json`; `content/scenarios/ph_geometry.json` |
| Maintained qualification | `tests/magic_periodic_cases.gd`, `magic_periodic_mod_cases.gd`; `tools/verify_magic_periodic.ps1`, `verify_magic_periodic_mod_support.ps1`; `scripts/startup/startup_shell.gd` fixture dispatch |
| Repository documentation | Periodic/timed/immediate/casting/enemy contracts, IMP-034/058/041 execution evidence, backlog/readiness and artifact cleanup |

The [final audit](../../../main_project/tests/.runs/periodic-dev/cleanup-verification.json)
independently checked16 selected passing reports /687 assertions, with the scoped
earlier evidence reuse stated above. Final timing and affected immediate/continuous
caller reports each match all527 current runtime/content/native inputs. This
does not turn scoped earlier courses into an unrequested comprehensive checkpoint.
New contract/ledger links and Git whitespace checks pass.

Compacted31 exact owned inactive roots/sandboxes after every owned launcher was
collected and the ordinary non-elevated engine/decoder inventory was empty.
Verified635 archived unique-input members and236 retained evidence hashes before
and after removing668 disposable files /7,133,005 logical bytes. A post-compaction
snapshot retained297 files /4,941,313 logical bytes /5,262,952 allocated unique
bytes, before small final audit writes. Independent archive/payload/evidence
verification passed for all31 roots. See
`main_project/tests/.runs/periodic-dev/cleanup.json` and `cleanup-verification.json`.

Containment and no-reparse checks guarded every removal. Mod/native/settings inputs,
source/fixture identities, failures, logs and reviewed captures remain. No full
build/export was created or retained. Unrelated roots, real player storage and
external/reference/base data were untouched. The older global inventory/eight
largest consumers are reused as explicitly historical metadata, not a new whole-area
measurement. All broader gates above remain deferred.

Completion timestamp: 2026-12-09 19:32:29 EST (71 minutes 55 seconds elapsed).
