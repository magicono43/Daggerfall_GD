# IMP-020 enemy presentation follow-up

Issued attachment authorizes implementation, focused mod review/repairs, rendered
presentation and a direct preview. Start **2026-11-29 21:31:56 EST (UTC−05:00)**.
Source baseline is `55a0c21a2aeda79174091ff9d7f0b8de9bb2fc23`; initial tree had
only the already prepared IMP-020 task note modified. No branch/commit/push,
other chat, subagent or external message was used. Existing acceptance history
and other task work are preserved.

Implementation and source/provenance mapping are in the
[presentation contract](../ENEMY_PRESENTATION_CONTRACT.md). New DATA profile/image
definitions, compatible explicit archetype bindings, AV resource/instance owners,
normal session composition, narrow NPC/COMBAT projections, optional debug overlay,
scoped controlled cue seam and direct review launcher are delivered. This is a
new bounded presentation contribution; it neither reopens accepted IMP-020 nor
accepts all of IMP-024 or advances IMP-019's later increments.

## Focused verification ledger

The registered selector is **enemy-visuals / enemy-visuals-v1**, through independent
`tools/verify_headless.ps1` and `tools/verify_rendered.ps1`. Its exact maintained
inventory is `tests/enemy_visual_inventory.json`, schema
`enemy-visual-inventory-v1`. The runner checks unique exact names, count, fixture,
engine/display, expected/actual values, source guards and diagnostics.

Development results retained as historical attempts:

| Root below `main_project/tests/.runs/` | Result and scope |
| --- | --- |
| verification-headless-3cdae0d0f55146e88555d801af852fa5 | Initial course; caught incorrect test treatment of already captured loose bytes, orientation tie rounding and provenance expectation. No owner/gameplay failure was hidden. |
| verification-headless-e5a1a682b3b04fd8b4aff8427fd97bd7 | All 60 child assertions passed; runner inventory had changed during development, so parent report remains incomplete. |
| verification-headless-c2fef44f70084f479c035c24b27fec36 | Passed then-current 62-assertion exact inventory. Later package/death/UI checks require fresh final evidence. |
| verification-rendered-53b241f1391349d6a76bb7b2791a8a56 | All 68 child assertions passed; exposed missing expected-count assignment in the new runner branch. Parent report remains incomplete; branch repaired. Captures exposed clipped preview controls. |
| verification-rendered-6f40ca567f3544909757169eb546edfd | All 71 then-current child assertions passed, with actual solid occlusion and improved controls. Later assertion edits mean the parent inventory report remains incomplete. |
| verification-headless-e9809de61c29410d9d4f5ddb5379de19 / verification-rendered-da5b9997d7d04f33838dcf88231ddb0a | Passed intermediate 65 / 74 exact inventories, before the final real unequal-direction and attachment-retirement cases. |
| verification-headless-5a2c92d218b2452dab21b9eedf678364 / verification-rendered-eb6472c7b9924610a58e62648706be15 | Passed 66 / 75 after the real unequal-direction case; superseded by the final attachment-boundary guard/check below. |

Final focused results:

| Root below `main_project/tests/.runs/` | Result |
| --- | --- |
| verification-headless-8f2961a92bcb4ad79897d5554c7a82f0 | **Passed, 67/67** final exact maintained assertions. |
| verification-rendered-3f76ba8391be4455927e003992c8ff2b | **Passed, 76/76** final independent D3D12 rendered assertions. |
| verification-headless-5c321409860b4bbba04121ae7d840dfe | **Passed, 106/106** affected construction compatibility assertions. |
| verification-rendered-7178ca359a914b4bb45e208d4cb47bc9 | **Passed, 108/108** independent rendered construction compatibility assertions. |
| verification-rendered-5b055bbbe23f40c38c06c22742636320 | Direct preview's 22 assertions passed, but strict diagnostics rejected engine leak warnings because the preview returned with an active controlled session. Incomplete report preserved; not counted as passing. |
| verification-rendered-02b51fe4eb66481da3e68e5fc18a3eb4 | **Passed direct launcher smoke, 22/22**; corrected preview retires through CORE before return. Native window-close notification traversed the preview close handler. No leak/resource-in-use diagnostics; automatic compaction completed. |

The direct launcher smoke qualifies its engine-version check, native-close path
and normal session retirement. It predates only the final resource-attachment
guard and extra unequal-direction fixture; both are qualified by the final
67/76 owner/renderer runs. The launcher/close/retirement implementation remains
unchanged after its pass. Construction compatibility covers the changed archetype
schema/composition; later changes are isolated to AV attachment and this course's
new fixture assertions. Earlier incomplete reports are not relabelled as passing
and do not qualify later source revisions. Final batch compaction is recorded
below after its owned maintenance child returns.

The course uses real CORE/DATA/MOD/RULE/TIME/CHAR/ITEM/LOC/MOVE/NPC/COMBAT owners.
Sensing capability/effect/relationship context and downstream hit acknowledgements
remain controlled, consistent with current IMP-019 scope. Hurt/death cues are
explicitly controlled and do not mutate health, cancel attacks or create corpses.
The small magenta/cyan replacement is a deliberately authored valid mod example,
not a required-art fallback. Full classic art stays external/read-only.

The final assertion inventory covers all 195 selected source frames; finite/range/
direction/strike validation; actual publication failure and repair; two ordered
packages using add/replace plus captured loose patch; actual export pixels,
archetype binding, renderer sampling/scale/pivot and declared mod death cue;
real owner attack/marker/skipped frames/pause; eight directions and special rat
mirroring; unequal sequence phase; no collision/RNG/receipt/contact changes from
rendering, disabling or replacing art; four independent actors and a bounded
twelve-actor texture-sharing/query observation; missing required source recovery
without rejected physical admission; duplicate/unbound/stale cues; actor/layout/
session retirement; rendered camera angles/distances, live motion, stable soles,
real occluder/depth, sampling, controls/focus/scroll and retained captures.

Performance observations are measurements, not acceptance budgets or full WORLD
population claims. Preparation includes the complete current adapter composition
and pinned full DATA inputs. Final headless observation: **21.99 s** full candidate
preparation, 1,000 four-actor sync/current-timeline queries in **123.1 ms**, and
1,000 twelve-actor sync passes in **349.3 ms**, with **zero** added image decodes.
Independent rendered observations are 21.10 s / 127.2 ms / 347.9 ms. Measurements
ran without a competing demanding job; they do not establish full population or
frame-time budgets.

## Focused mod-support review

Applied the repository `review-mod-support` skill to this new visual path only.
Followed stock bindings → ordered package add/replace → captured loose patch →
atomic DATA publication → media export/source decode → AV realization → actual
actor Sprite3D output. This does not reuse the old IMP-020 review as certification.

Findings repaired within the issued authority:

1. **Independent attack FPS would mislead mod authors.** Attack rendering follows
   captured COMBAT phases. Removed attack `fps` from the schema/baseline and
   reject it; sequence repeats/strike index vary pose timing within each phase.
2. **Unity/Godot Z conversion needs the opposite cross-product sign.** Reversed
   the angle sign so actor-left selects unmirrored record 2. Maintained eight-axis
   and exact tie tests now specify the intended convention.
3. **Equivalent image IDs could duplicate texture allocation.** Share resolved
   textures by content/source address, while size/pivot/provider remain per image
   definition. Independent actor phase and material flags remain per instance.
4. **New selector initially lacked its expected-count assignment.** The runner
   now requires the versioned exact inventory rather than accepting the child
   count alone. Initial incomplete attempts remain recorded above.
5. **Tree attachment is another callback boundary.** Preparation's scope check
   originally preceded `add_child`. A tree-entry listener could retire the actor
   before AV stored its instance. Compose children off-tree, then recheck the
   complete binding/generation after attachment and free obsolete results. The
   maintained course retires a real constructed actor inside `child_entered_tree`
   and requires no resurrected instance or orphan root.

The published mod example also has three entries in one idle direction and one
in another. A real camera-direction transition at retained phase 0.8 must select
the expected published image ID without resetting phase. The extra image IDs
resolve the same export and must share one texture. This supplements the pure
sequence boundary test with the actual renderer and resource path.

Supported extension forms are data sprite profiles/images, per-direction ordered
sequences/mirroring/strike, looping/cue FPS, normalized pivot/metre size/profile
scale, nearest/linear sampling and existing declared PNG media exports. The
review checks actual visible publication outcomes, not a private texture swap.
3D, shaders, executable providers, spell/ranged/transformation, persistence and
new mod runtimes are explicit unsupported or future integrations. Final focused
results recorded above qualify the repaired supported forms only.

No unresolved defect was found within these reviewed supported forms after the
67/76 recheck. This is a bounded feature review, not certification of every
engine/mod capability or later owner integration.

Changed files for review:

- DATA/content: `content/npc/archetypes.json`, `visuals.json`, README/DFU license;
  `scripts/data/enemy_visuals.gd`, `enemy_archetypes.gd`, `classic_access.gd`;
  `tools/build_enemy_visual_baseline.py`.
- AV: `scripts/av/enemy_visual_resources.gd`, `enemy_visuals.gd`.
- Narrow owner/composition interfaces: `scripts/npc/enemy_construction.gd`,
  `scripts/combat/enemy_attacks.gd`, `scripts/session/session_shell.gd`,
  `scripts/startup/provider_boundary.gd`, `startup_shell.gd`.
- Maintained qualification/review: `tests/enemy_visual_cases.gd`,
  `enemy_visual_inventory.json`, `tools/verify.ps1`, `review_enemy_visuals.ps1`,
  `run_artifacts.ps1`; presentation/construction/attack contracts, IMP-020 progress,
  this execution/audit record and the cleanup guide entry.

Paths in this list are relative to `main_project/` except the design documents.
Changes remain uncommitted for GitHub Desktop. No native dependency or engine
configuration changed.

## Human review and deferred gates

The direct `review_enemy_visuals.ps1` launcher prepares a fresh isolated preview
without first running a verification suite. It shows real placed actors, actual
sensing/movement and captured attacks, orbit/distance/height/facing controls,
pause, debug collision overlay, a solid occluder, classic reference images and
the visible published replacement. Facing/cue controls and missing downstream
damage/death integration are labelled. Controlled cues do not certify gameplay.

Current reviewed captures (retained after compaction):

- [Classic fronts and published replacement](../../../main_project/tests/.runs/verification-rendered-3f76ba8391be4455927e003992c8ff2b/project/tests/.runs/scenario-1/enemy-visual-80.png)
- [Solid world occlusion](../../../main_project/tests/.runs/verification-rendered-3f76ba8391be4455927e003992c8ff2b/project/tests/.runs/scenario-1/enemy-visual-20.png)
- [Side view during captured attack wind-up](../../../main_project/tests/.runs/verification-rendered-3f76ba8391be4455927e003992c8ff2b/project/tests/.runs/scenario-1/enemy-visual-110.png)

Use installed PowerShell 7 from **any directory**:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_enemy_visuals.ps1'
```

Its executable path was verified present. Keep the terminal open until the review
closes and automatic compaction finishes. The scrollable left panel exposes
controls and pending-gate notes at smaller view sizes. Human appearance acceptance
remains open; agent captures and automated checks do not self-accept the result.

**Deferred, awaiting explicit user instruction and authorization:** comprehensive
feature/project checkpoint, broad regression/integration/stress/performance/
platform sweeps and Windows debug/release exports. None was run. Real damage/
death/corpse/loot, first-person weapons, full AV-001/002/007/008/IMP-024, spatial
audio, WORLD population, native SAVE/full entry and M2 remain with their named
owners. No readiness claim for those gates follows from these controlled courses.

## Artifact cleanup

All **15 exact owned roots** are compacted, including the preview's earlier
automatic compaction: **28,498 files / 3,250,931,956 logical bytes** of copied builds
and caches removed, **27,340 source ZIP entries** verified. No completed owned full
build is retained. Reports, incomplete attempts, typed inputs, source identities,
logs, authoring example inputs and necessary reviewed captures remain. The source
ZIPs reconstruct executed source, while authoritative matching native/bank inputs
remain in their normal project locations. No classic/reference/toolchain/user
source was deleted and no gameplay check was rerun for cleanup.

The [machine audit](IMP-020-ENEMY-PRESENTATION-2026-11-29.audit.json) records exact
roots, report/source/capture/archive hashes, current-input freshness, cleanup
receipts and the final storage inventory. The complete directory-entry inventory
measures **18,348,277,718 logical bytes**, without following links. Global allocated
storage is explicitly **unmeasured**: the costly read-handle allocation pass was
stopped after all exact owned compaction had completed. No logical-as-allocated or
free-space claim is made. The eight largest older roots are identified by path
and logical length in the audit and remain protected outside this exact owned list
pending their own activity/unique-input/retention qualification. This is not a
historical content audit or authorization to delete their evidence.

Completed **2026-11-29 22:35:34 EST (UTC−05:00)**; elapsed **1 hour 3 minutes 38 seconds**. Final source hashes match the final 67/76 reports; all four current capture hashes match; `git diff --check` passed. Human appearance acceptance remains open.
