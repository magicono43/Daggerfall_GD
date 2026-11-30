# Classic enemy visual catalog and direct-review cleanup

Started **2026-11-30 09:44:45 EST (UTC−05:00)**. The user authorized completing
the remaining enemy art catalog now and checking the combat review's missing
terminal compaction message. Initial inspection estimated 1–2 hours. The working
tree was clean at `99c50598ba6307b362f9cc841aff6777d701f02b`; the user's Increment-4
polish commit is preserved. This follow-up does not accept Increment 4 for them.

## Delivered content and ownership

The existing `av.enemy-visuals` owner publishes a second shipped contribution,
`content/npc/classic_visuals.json`. It adds 3,704 explicit frame definitions,
73 profiles and 62 stable appearance selectors. Combined with the preserved
rat/knight/watch catalog, this is **3,899 frames / 76 profiles / 62 classic IDs**
across **59 texture archives**, in a 4,037-record catalog. No classic pixels or
reference files are copied into source control.

`kind:"appearance"` has the existing schema version, `classic_id`, `label`,
explicit `profiles:{male,female}` and provenance. Its references are validated
atomically with normal DATA publication. `enemy_visuals.appearance(definitions,
classic_id,gender)` makes a detached point projection; unknown IDs/genders fail,
and the unused Horse ID 39 explicitly returns `profile:"none"`/`omitted:true`.
The lookup does not scan or copy the catalog. Normal package patches and captured
loose overrides can change the selectors and profiles.

These are **visual bindings**, not invented canonical gameplay archetypes. An NPC
content owner can bind the selected profile to its existing `visual` field when
it introduces that actor. Current synthetic course bindings and their stats,
body shapes, locomotion, attacks and identities remain unchanged. This makes the
remaining art available to future owners without inferring gameplay from pictures.

The bounded renderer already handles the four delivered states: idle, move,
primary attack and hurt, each with eight directions. All profiles use its existing
owner-captured attack timeline and first visible strike boundary; additional
source damage markers never create additional gameplay commitments. Baked hurt
blood uses the delivered accessibility policy. Classic death remains omission,
with real corpses/loot owned by their future integration.

## Source trace and intentional corrections

Read-only evidence is pinned DFU 1.1.1 `Utility/EnemyBasics.cs` and
`Internal/DaggerfallMobileUnit.cs:GetStateAnims`, the latter's orientation/frame
selection and flying cadence, plus external classic texture headers. DFU is MIT,
copyright Daggerfall Workshop. Classic imagery remains user-supplied Bethesda
content. PROJECT-DATA-D01 authorizes this replaceable baseline; original executable
parity is not claimed.

Mappings include no-idle movement reuse, flying idle/move cadence, the rat idle
mirror table, ghost/wraith idle/move/attack mirroring, the female thief idle record
11 correction and slaughterfish's endpoint-safe ping-pong cycle. Source dimensions,
signed scale and sole pivot follow the existing metre interpretation.

Vampire Ancient TEXTURE.285 record 6 has five frames, while the shared source
attack sequence names frame 5. For that exact source SHA-256 and count, the
baseline holds frame 4 instead. Both mirrored occurrences retain their correction
provenance; original sequences and expected inputs remain in
`classic_visual_inventory.json`. This is an explicit routine project correction,
not a guessed extra frame or a modification of source files.

The maintained GDScript authoring tool `tools/build_enemy_visual_catalog.gd` reads
headers and source tables, validates the complete generated product before writing,
and requires the pinned expected inventory. `classic_visual_inventory.json`
retains source hashes, dimensions/counts, flags and original primary/alternate,
ranged and spell sequences. Extra ranged/spell/transformation archive frames are
already addressable images. Their **gameplay route selection and special-state
timing remain for the corresponding future owners**; this follow-up does not
silently enable casting, projectiles, transformations or multi-strike semantics.

## Review and cleanup behavior

Run the direct art gallery without a preceding verification suite:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_enemy_catalog.ps1'
```

Use Previous/Next, Gender, State and Direction. The gallery fits sprites for visual
comparison; it is not a world-scale or gameplay encounter. Close it with Close or
the native title-bar close, keeping the terminal open until cleanup finishes.
The [binding inventory](../CLASSIC_ENEMY_VISUAL_INVENTORY.md) lists every classic
ID and its male/female profile, including shared art and explicit omission.

The combat launcher intentionally runs the live project with disposable storage,
so there is **no copied build**. Previously it did not compact that storage or
print a cleanup summary. The user's completed run
`physical-review-0c2fe2cf7f2e42b8bf7796f0eed11569` retained a passing 33-check result
and storage, consistent with that missing cleanup step; no engine error is recorded.

`Complete-DirectReviewArtifacts` now checks an exact contained owned root and
successful returned child, rejects reparse paths, archives non-cache disposable
inputs, independently verifies ZIP entry hashes, then removes only roaming/local/
user payloads. Reports, logs, identities and captures stay in place. It prints
**“Direct review storage compacted … No copied build was created.”** on normal
successful closure, including the tested lethal-player route. Failed runs preserve
their diagnostic payloads for investigation instead of reporting successful cleanup.

## Focused qualification

Reports, exact input identities, inspected captures and final cleanup quantities
are recorded below. No broad project/feature
matrix, dungeon corpus sweep, stress/platform checkpoint or Windows export is
authorized or performed by this follow-up.

| Command/scope | Outcome and exact root under `main_project/tests/.runs/` |
| --- | --- |
| `review_enemy_catalog.ps1 -Check -Headless` | **289/289**, `enemy-catalog-review-6055e8c67c9940dfb9babfc5d820cf17/result.json` |
| Independent `review_enemy_catalog.ps1 -Check` | **295/295**, `enemy-catalog-review-f0bc7a6967d846a8ba4a30fa0fe60861/result.json` |
| Existing enemy-renderer headless caller | **67/67**, `verification-headless-44675dcc4e4c404eb6b3badfa8c616e7/report.json` |
| Independent existing enemy-renderer rendered caller | **76/76**, `verification-rendered-e552ebac508c4ddeaf2ed273c02ab06a/report.json` |
| Actual player-defeat direct smoke | **39/39**, `physical-review-ceb33fa2ddfb4567931c40867a5976db/result.json`; includes real CHAR death and successful archive-verified storage compaction |
| Current stock gallery `-SmokeTest` | **11/11**, `enemy-catalog-review-7c92729a1c6b4446881847c70905951d/result.json`; actual Previous/Next/Gender/State/Direction/Close handlers, close notification, five page bounds and archive-verified cleanup |
| Current combat normal-exit `-SmokeTest` | **38/38**, `physical-review-406d33606bfc4c8c9478b4680b8840c3/result.json`; real input/pool outcomes and successful terminal cleanup message |

Both full visual-course commands pin and assert all 59 archive hashes, realize all
76 profiles, decode all 3,899 frames, test the 62 male/female selectors, reject a
missing binding before publication, repair through real package publication,
observe captured loose precedence, and verify detached projections/resource
release. Exact distinct assertion inventories are maintained in
`tests/enemy_visual_catalog_inventory.json`. The existing renderer course checks
real actor construction/placement, timing, scoped cues, source sharing, replacement,
retirement and failure behavior for the delivered representative encounter.

The visual-course pair had identical 14 runtime/test input hashes, each stable
before/after its process. Later edits only format gallery labels and add smoke-only
stock button checks/representative captures. The catalog qualification body,
DATA adapter, definitions, renderer, source interpretation and exact full-course
inventories are unchanged. The focused current preview below covers those UI edits;
the earlier full-course results are reused within that explicitly unchanged scope.

With the complete current adapter composition and 4,037 visual records, the final
headless/rendered negative-plus-repaired publication sequences took 42.15/42.93 s
total, respectively. Each includes **two preparations**, so those values are not
single-startup times. One thousand narrow selector queries took 31.55/33.82 ms.
They ran without another demanding job. These observations establish exercised
scope, not an invented performance budget or broad stress qualification. Only
selected profiles realize textures during normal use; the whole catalog is not
copied by point lookups. The existing classic source cache remains bounded at
64 archives; the 59-archive catalog fits without widening that allocation policy.

Inspected full-course captures include page 1's side-facing creatures and page 7's
female class art, with all cards in bounds. Current focused captures and smoke
outcomes are recorded below. These are genuine classic pixels through the normal
decoder/AV resources. Gallery sprites are fitted for comparison; these screenshots
do not certify canonical body shapes, world-scale NPC population or physical devices.
The current stock preview prepared the complete adapter composition once in
22.63 s. Its page-2 ghost/wraith side view and page-6 female thief-family idle
captures were inspected after the label fix. Button signals and the native-close
notification handler were exercised automatically, not through a physical mouse
or OS-generated title-bar event. Human appearance/device approval remains open.
The authoring tool reproduced both shipped JSON outputs byte-for-byte after all
checks; no unqualified regenerated asset difference was introduced.

The first catalog run decoded every frame and realized every profile, but source
table review caught incorrect numeric-identity assumptions in the initial special
cases: Ghost is 18, Slaughterfish is 11, Wereboar is 14 and Zombie is 17.
The generator now selects those special rules by the traced source label; explicit
identity/ordinary-animation assertions guard the distinction. Slaughterfish has
six forward frames and ten ping-pong entries, verified against TEXTURE.266.
The earlier failed and superseded runs remain failure/development evidence.

A mistaken notification constant in the new gallery test caused a parse failure.
It was corrected to `Node.NOTIFICATION_WM_CLOSE_REQUEST`. The shared fixture
loader now also checks `can_instantiate()` and emits an incomplete failure result
instead of leaving a parse-failed fixture waiting for timeout. Original diagnostics
are preserved; no zero-count/incomplete result can satisfy the exact inventory.
Final source review also aligns idle cadence with the selected source animation
table: a reused movement loop retains 6 fps, with the existing 10 fps flying
override. It does not inherit the 4 fps true-idle cadence accidentally.

## Remaining future work and acceptance

Human appearance/device acceptance remains open. Canonical NPC gameplay definitions
and actual world population must explicitly select these profiles when delivered.
Future ranged/spell/transformation owners still qualify their special timing and
state selection. Native SAVE, real flight/swim/fall integration, corpse/loot and
quest integration, full IMP-024 composition, complete WORLD entry and M2 retain
their named gates. These limits do not undo accepted IMP-020 gameplay increments.
Carry forward IMP-019's existing future-owner ledger; this catalog does not close
parent IMP-019 or self-accept its Increment 4.

Comprehensive qualification and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. Changes stay uncommitted.

## Cleanup and delivery evidence

All owned jobs returned before final batch cleanup. Two copied verification
runtimes were compacted using closed receipts, source/report hashes and verified
source ZIPs: **439,554,728 copied/cache logical bytes removed**. Ten direct roots
were checked: six had already completed the new automatic compaction, while four
inactive development/reported-user roots were archived and compacted under standing
authorization. Together the direct cleanups removed **108 files / 1,963,926 logical
bytes**. Exact checks found no remaining direct disposable payloads; no full copied
build is retained. Reports, logs, failure evidence, unique inputs, identities and
reviewed captures remain. Gross payload lengths are not net allocated/free-space
claims.

The metadata-only final retention sample measured **18,646,264,505 logical bytes /
152,375 files** across `.runs`. Its eight largest older roots are recorded and
protected outside this task's qualified ownership. Allocated storage was not
measured. Exact manifests/receipts are under
`main_project/tests/.runs/enemy-catalog-audit-2026-11-30/`.

The [compact machine audit](ENEMY-VISUAL-CATALOG-2026-11-30.audit.json) records
report, current/reused input, capture and cleanup hashes plus changed files. Task,
readiness/backlog and IMP-024 prerequisite notes now explicitly track this delivered
catalog. Delivery links resolve and `git diff --check` passes. No commit, branch
change, agent, new chat, comprehensive checkpoint or export was created.

Completed **2026-11-30 10:17:09 EST (UTC−05:00)**, elapsed **32 min 24 s**.
Implementation, targeted checks and cleanup are complete; human appearance/device
review and the explicitly listed future-owner gates remain open.
