# Enemy spellcasting delivery and mod support review

User requested autonomous enemy selection/casting using the delivered shared
casting, immediate healing/damage and projectile/impact AV, then separately
requested a mod support review with repairs. Started **12:21:28 PM EST
(UTC−05:00), December 9, 2026**, estimated2–4hours. Initial worktree was clean atop
`c508cc5a178ef2a61df5bf0b60226a1d3a955764`. Godot 4.7.2 `ed1daf0bf` and existing
native adapters remain unchanged. Work is uncommitted.

## Implementation

The [owner contract](../ENEMY_SPELLCASTING_CONTRACT.md) defines the bounded
delivery, current-state purposes and release conditions, DATA interfaces,
native boundary and explicit future work. Main additions are NPC tactical and
native owners, validated tactics/purpose DATA, replaceable Imp/Shaman archetypes,
four supported native spells, source-informed casting art, rare PH random
candidates, normal shell phase integration and exact technical continuation.

DFU trace read-only: `EnemyEntity` Imp/OrcShaman spell lists, `EnemyMotor`
ranged/touch selection, `EnemyBasics` mobile 1/21 and `DaggerfallMobileUnit`
Spell state/fallback. A bounded actual classic probe decoded MONSTER.BSA careers
1/21 and all 20 Shaman casting frames from TEXTURE.276 records20–24. No source
bytes were modified. Career hashes and intentional native loadout/value choices
are in the authored content. Bethesda media remains external; MIT mappings use
the existing NPC license notice. Unsupported source effects/defenses/special loot
are explicit pending metadata.

Development checks caught and repaired:

- NPC casting used the wrong melee projection and could overlap a live strike.
  It now checks actual COMBAT presentation; COMBAT also checks actual MAGIC.
- Release revalidation initially treated its own cast's `block_start` as a
  cancellation. Release checks interruption/physical restrictions directly.
- The encounter facts exposed no NPC ally visibility. Same non-none teams now
  provide explicit allies and current no-effects resident visibility facts.
- Sensing's throttled prediction samples were mistaken for per-tick sight
  authorization. Casting now requires the fresh accepted sight observation;
  bounded motion samples supply lead separately. The 1ms native course covers
  the cadence mismatch.
- Later MAGIC/MOVE owners could lose the already settled interval after an
  earlier combat/AI technical recovery. The shell now continues those phases
  through the same current packet, with owner-settled proof and no new time.
- Legacy duplicate noncasting guards in layout population and authored PH
  scenarios rejected qualified casters. Current consumers use the shared
  capability closure, preserving unsupported physical/loot/effect rejection.
- Native reconstruction now implements its required empty identity registration,
  link acknowledgement and unchanged runtime-state projection.

## Mod support review

Requested separately after implementation. Review scope is
assigned native/classic spells, tactics/purpose profiles, playback art/media,
publication/precedence/content locking, current actor caches and supported native
restoration. This is not a general project audit or new effect-family framework.

Findings repaired and covered by focused checks:

1. **P2 — Unsafe later mixed component admitted by AI utility.** The first
   useful component returned early, so a mod could publish a complete supported
   mixed spell whose later level-scaled magnitude exceeded the actual health
   executor's safe numeric domain. AI would repeatedly choose an unexecutable
   bundle. Utility now validates every component before returning usefulness.
   The review fixture publishes such a native bundle and asserts it is skipped.
2. **P2 — Native tactical/knowledge association incomplete.** The new cadence
   participant checked NPC/policy but not required learned spells. A malformed
   generation could omit knowledge or cadence and silently initialize new grants
   or reset a phase after restore. Links now require actual assigned MAGIC
   knowledge and cadence for autonomous grants, without storing past decisions.
3. **P2 — Actor removal during a trusted callback could strand the tactical
   roster.** A selected actor removed inside admission was left in the pending
   roster and could acquire a recovery hold that could never finish. NPC now
   rechecks current residency before/after the callback and releases that entry;
   scope retirement remains a separate stale-operation result.
4. **P2 — Predicted clearance segment ended at current distance.** A lead point
   beyond the target's present distance could leave the last part of the
   predicted shot unchecked. The query now covers the actual predicted point
   plus selected projectile/target geometry. Lead still uses bounded accepted
   samples and actual released collision remains authoritative.
5. **P2 — Omitted melee preference still fell through to COMBAT.** A ranged-only
   mod could accidentally start melee after the frame claim expired. The actual
   COMBAT exclusion now honors the current policy even without a retained claim.
6. **P2 — Casting movement modes were not consumed by MOVE.** The exposed
   `stop`/`slow` names did not match MOVE's `hold`/`reduced` names. The owner
   translates them and applies the authored spell multiplier once, without the
   physical attack multiplier. Stock actual body travel and the modded real
   movement context are asserted.
7. **P2 — Current source lifetime and readiness projections were incomplete.**
   Actual NPC removal could leave its learned book or paid recovery orphaned;
   the public construction projection always reported unready. Removal now
   releases knowledge and useless recovery, retaining in-step elapsed delivery
   only until the independent paid flight advances. Readiness reads MAGIC.
8. **P2 — PH/relevance consumers still described casters as unsupported.** The
   original three fixed Imp exclusions and absent relevance entries prevented
   the supported baseline from reaching ordinary play correctly. The original
   guarded fixed markers now bind `dungeon-imp`, both caster archetypes use the
   explicit relevance bands, and all 17 random markers declare a replaceable
   +0.4m flying-centre offset. A caster-heavy real map check caught and repaired
   the original full-capsule floor overlap; no reroll, required-source omission
   or source-byte rewrite is used.

Malformed optional cast state types now return classified schema rejection
without raising a validator error. Prediction velocity also checks sample age
as well as the interval between its two accepted samples.

The reported exit-time resource leak was fixture-only: an anonymous signal
handler captured the fixture/core. Replacing it with a named handler removed the
ObjectDB/resource shutdown errors in subsequent native writer runs. Production
owners retain weak lifecycle references and current state only.

## Focused verification ledger

Maintained entry: `main_project/tools/verify_enemy_spellcasting.ps1`, disposable
storage, fixed seed, actual normal startup adapters and controlled encounter
placement on real PH geometry. The single-actor fixture removes population from
its copied layout declaration and supplies an explicit guarded NPC slot; it does
not pretend an uninitialized population is a saveable visit. Conditions/pools
and start odds in override courses are explicit controls; MAGIC, CHAR, physics,
audio, native generation and normal shell clock/order remain real.

| Scope | Current evidence | Remaining obligation |
| --- | --- | --- |
| Source probe | `enemy-spell-ai-dev/source-probe.json`; careers 1/21, all 20 casting frames and Imp remains 406/5 decoded | No complete catalog/parity claim |
| Stock close cast, real damage, actual stop and resource-empty melee | `enemy-spellcasting-headless-3c2be74ea6294461b67baf3d11e5f5e7`: **40 passed** | None in bounded course |
| Mod review: replacement, stable native/classic IDs, loose precedence, art, locking, movement, native links and callback removal | `enemy-spellcasting-headless-9b77b1b3a844451683c585dabe1d794a`: **77 passed** | Other families remain unsupported |
| Exact decision retry after choice/ready/start | `enemy-spellcasting-headless-629b5c1f964d40f2b7e97c403cf232da`: **104 passed** | No new time/roll/payment on retry |
| Unpaid cancellation / paid flight native SAVE and fresh process | `enemy-spellcasting-headless-076f6cf886374504b3106be2e3ad4fa9`: **97 writer +23 reader passed** | No replay, both clean shutdowns |
| Sight/memory, ally risk, strict yaw, facing loss and actual source removal | `enemy-spellcasting-headless-0db8b0610b2f41ed88fb5079aa6c8fb2`: **44 passed** | Ally visibility uses the labelled controlled provider below |
| Actual cast frames / heal / released projectile / impact / audio | `enemy-spellcasting-rendered-b4972de71aca44f4936edecd47aa7a87`: **86 passed**, captures reviewed | Physical-device input not claimed |
| Full current adapter composition and caster-heavy ordinary PH roster | `enemy-spellcasting-headless-8aaec073810b401c89fdd165d88878c2`: **35 passed**; 42 sources, 41 actors, 20 casters | Focused cost sample, no general performance budget |
| Existing player health caller on ordinary PH | `magic-health-headless-600d67d3736c42c6931f25d7c9dd4689`: **32 passed** | Other existing suites not rerun |
| Invalid data candidate / all tiers | `enemy-spellcasting-headless-e834e70eba3b493bba772774fe75a51f`: **10 passed** | Missing purpose, zero denominator, unsupported purpose and unused-tier missing spell reject atomically; repaired candidates pass |
| Comprehensive / platform / corpus / exports | **Deferred, awaiting explicit user instruction and authorization** | No execution authorized in this session |

Run names above are beneath `main_project/tests/.runs/`. Each maintained launcher
records engine/HEAD, actual runtime/fixture/native hashes and external-source
hashes in `source-identity.json`, checks them again at process completion and
checks result/exit/stderr independently. All listed runs completed with stable
inputs. Subsequent edits only update documentation; no runtime/preparation reuse
is claimed across changed gameplay inputs.

The solo current-composition run prepared in 18.687425s. Across 24 ordinary 50ms
intervals, enemy spell decisions took 0.362–0.728ms (median 0.366ms), with no MAGIC
index rebuild. Before the missing relevance membership was repaired, the earlier
38-actor/17-caster sample used 2.126–7.639ms. These are directly scoped samples
with different rosters, not a general benchmark or a claimed budget. Current
relevance avoids tactical work for unrelated distant casters.

The boundary course's `AllyObservation` supplies visible/hidden allied capsule
observations while the real static-space sweep and physical projectile contact
remain active. This qualifies the tactical visibility interface, not an
undelivered concealment effect family. The rendered course explicitly restores
the review window's focus requester before controlled ticks; other requester
pauses remain effective. It quiesces old flights through real mana/time, waits
for actual AV cleanup, then captures a fresh actual release/contact. Audio is
the real world mixer: 48kHz, 6656 frames, peak 0.5816025734 from the impact voice.

Reviewed current captures:
[casting](../../../main_project/tests/.runs/enemy-spellcasting-rendered-b4972de71aca44f4936edecd47aa7a87/enemy-casting-windup.png),
[projectile](../../../main_project/tests/.runs/enemy-spellcasting-rendered-b4972de71aca44f4936edecd47aa7a87/enemy-projectile.png),
[impact](../../../main_project/tests/.runs/enemy-spellcasting-rendered-b4972de71aca44f4936edecd47aa7a87/enemy-impact.png),
[mixed audio](../../../main_project/tests/.runs/enemy-spellcasting-rendered-b4972de71aca44f4936edecd47aa7a87/spell-impact-mixed.wav).

Development failure reports remain evidence of failures, including fixture
publication mistakes and source changes detected while prototype checks were
running. Only final runs with unchanged input hashes count as final passes.
Controlled payload evidence from older work is not substituted for actual AI.

## Remaining limits

Physical ranged weapon lifecycle, finite ammunition, timed buffs/debuffs,
additional effect families, full classic spell/enemy catalogs, unrestricted
condition/faction/QUEST integrations, parent IMP-020/024/033/041 acceptance and
M2/M4 joint gates remain open. Existing generic sensing/physical owner contracts
still govern future concealment/faction providers. Human physical-device testing
and broad Windows exports are not claimed.

## Artifact cleanup

The cleanup plan and independent recovery checks are in
[`enemy-spell-ai-dev/cleanup-manifest.json`](../../../main_project/tests/.runs/enemy-spell-ai-dev/cleanup-manifest.json).
All owned launchers returned, and a separate non-elevated engine/decoder process
check was empty. Exact strict-descendant paths and reparse safety were checked.
Inputs were archived and hash-verified before native PowerShell deletion of
`user`/`roaming`/`local`; root reports, identities, audit source and reviewed
captures were hash-checked unchanged afterward. **55 inactive runtime roots,
7,873,330 logical bytes removed; zero completed full builds retained.** No
authoritative, classic/reference, installed-tool or production user data changed.

The required metadata-only storage inventory found 175,150 files totaling
23,353,410,795 logical bytes and 19,292,406,408 unique allocated bytes before
cleanup, accounting for compression and hardlinks. See
[`storage-before.json`](../../../main_project/tests/.runs/enemy-spell-ai-dev/storage-before.json)
for the largest consumers and exact root inventory. Older unrelated roots were
preserved; this task does not claim to resolve the pre-existing retention backlog.
The eight largest logical consumers were:

| Historical root | Logical bytes | Allocated bytes, unique within root |
| --- | ---: | ---: |
| `verification-headless-0cde92838c9342cd94b617fbce6a7bcd` |262,707,397|88,528,920|
| `verification-rendered-4356bbc649e047858548df86c0329ba7` |231,450,965|234,311,688|
| `verification-headless-675ad9d62ccf461598550b9f68122efa` |220,537,173|220,562,656|
| `verification-rendered-a92d488de4994cd89633dbd912259244` |217,659,882|220,522,504|
| `verification-rendered-bcceb5b1b1004383a1e4727e90c50d08` |217,592,814|220,203,240|
| `verification-rendered-254aa05c78df4ae4bae675c3c670e44c` |217,375,984|220,196,536|
| `verification-rendered-5eae2bff7b4542d4ab82fa3702ebf952` |216,972,588|219,580,648|
| `verification-rendered-ca9905cfc8a9400e95242b1d7a3adc54` |215,194,099|217,820,856|

The final current invalid-candidate course also passed all 10 assertions. Its
separate hash-verified input archive and independently rechecked cleanup are
recorded in
[`cleanup.json`](../../../main_project/tests/.runs/enemy-spellcasting-headless-e834e70eba3b493bba772774fe75a51f/cleanup.json).

## Delivery checkpoint

Implementation and the separately requested mod review/repairs are complete
within this bounded scope and delivered for user review. The listed current
headless/rendered/native checks passed. A final hash comparison confirmed all 535
runtime/fixture inputs still matched the final rendered run, and changed-document
local links plus `git diff --check` passed. Documentation edits followed without
changing those runtime inputs. The comprehensive/export and parent/joint gates
above remain explicitly deferred; no parent or milestone acceptance is claimed.
All changes remain uncommitted for GitHub Desktop review.

Final independent checks found no remaining disposable runtime directories,
changed runtime inputs or missing local links. Combined cleanup removed 56
inactive runtime roots and 7,926,534 logical bytes, with both recovery manifests
complete and all necessary evidence retained. No engine/decoder was left running.

Completed **2:51 PM EST (UTC−05:00), December 9, 2026**, approximately 2h30m
after the 12:21:28 PM start. The final reliable checkpoint clock was
19:51:16 UTC (2:51:16 PM EST).
