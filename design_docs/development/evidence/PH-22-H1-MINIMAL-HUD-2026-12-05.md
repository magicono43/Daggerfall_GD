# PH-22 H1 — Minimal HUD, 2026-12-05

Implementation started **11:11:48 EST (UTC−05:00)** on 2026-12-05. The user issued
the [implementation prompt](../handoffs/PH-22-H1-MINIMAL-HUD-PROMPT.md) and supplied
both DFU references. Work remains uncommitted. This is a bounded UI-006/007 and
AV-005/006 contribution, not acceptance of whole PH-22, IMP-026, IMP-024 or M2/M3.
User appearance review/acceptance remains pending.

## Reference interpretation and delivered scope

References: `C:/Users/Kirk/Desktop/UI Polish Images Archive/HUD/2026-12-05_10-57.png`
and `2026-12-05_10-59.png`. Both show a tiny central aim cue, green/orange/blue
vertical reserves at lower left, an outlined mode icon beside them, and a small
classic compass at lower right. The second shows yellow top-centred action text.
DFU names that component `PopupText`; its separate mid-screen announcement channel
is not an owner decision/recovery surface. Both attached images were inspected
before layout implementation. No original-executable facing claim is made.

The normal **Explore Privateer's Hold** route now uses Minimal by default.
Compass/crosshair preferences are independently live/persisted; labeled vitals,
docked space, world resolution, HUD sampling and UI size remain distinct choices.
Heading/aim come from the actual camera and published AV frame. Mode indication
follows committed direct/cycle/remapped input. Current full/partial reserves stay
visible; Status exposes exact pools and disclosed effect details. Breath/effect
boundary displays use the existing projection rules, with controlled evidence
where real providers are missing.

A reusable session notice presenter handles committed mode, interaction,
ready/hand, native-load and quicksave-success feedback. It keeps finite displayed/
queued work only, merges owner semantic keys/context, drops oldest waiting work
on saturation and requires explicit supersession for replacement. Real monotonic
time expires notices while paused, covered or HUD-hidden. No toast queue/history
is saved. Required save/load messages, settings Retry Save, decisions and pending
owner recovery remain durable on their owning surfaces.

The actual Status shortcut previously entered the generic shortcut branch before
its dedicated handler. It now dispatches inside the approved shortcut priority
batch, preserving Inventory-over-Status precedence for simultaneous requests.
Quicksave/quickload failures now remain readable on a message surface in the bare
Minimal route. Pending interaction/remains recovery prevents the bare-world
branch from hiding its recovery controls. Gameplay rules, reach, pools, combat
and unmirrored stock hand presentation are unchanged.

See [GAMEPLAY_HUD.md](../../../main_project/scripts/ui/GAMEPLAY_HUD.md) for stable
targets, the `hud-profiles-v1` schema, media paths, whole drawing-view registration,
preferences, defaults, ownership/release conditions and SAVE exclusions.

## Source and artifact identity

Starting HEAD: `d1af3cc399ece1aaf629f7dbf69ad26ab86e8373`. Starting user changes were
the prepared handoff and its three decision/PH-index edits; they were preserved.
Each focused run has `source-identity.json` recording HEAD, engine SHA-256 and
current script/content/fixture/native input hashes, checked again on completion.
The engine reports **4.7.2 stable official ed1daf0bf**. Rendered scope is Windows
D3D12 Forward+ on the current Intel UHD 630. Fixtures use disposable storage,
32 zero seed bytes, DATA opening clock, the real production composition, ordinary
title controls and PH entry. The launcher verifies and holds read-only handles to
the exact source files in `content/scenarios/ph_geometry_resources.json`.

Classic compass/reserve pixels and FONT0003 remain external and read-only. The
five explicitly added interface-art names use the existing decoder/ART_PAL.COL.
Four unmodified DFU MIT mode icons are bundled with license and hashes in
[their provenance record](../../../main_project/content/ui/hud/README.md).
Stock fallback colors and layout/policy values are project presentation choices,
not exact-vanilla numerical claims.

Before capture: `main_project/tests/.runs/ph-hud-rendered-5da83ecb45ef4d0a9049dbd5d360f08d/hud-baseline.png`.
It shows the previous broad label/bar panel. Its initial preview failed strict
exit cleanup because the first driver version did not retire the active session;
the maintained driver now returns to title before exit. The image itself is an
authentic pre-change render, not qualification of that failed run.

## Focused verification ledger

Final run paths/counts and completion time are recorded below after the final
focused courses. No comprehensive checkpoint, corpus/stress/platform sweep or
Windows export has been run or authorized.

Earlier development evidence retained for diagnosis:

- First ordinary Minimal render: `ph-hud-rendered-6e5b8db5e47b408bbd1bb1b2dbfb13e5`
  (6 initial-entry assertions). This established the layout direction early.
- First integration headless attempt: `ph-hud-headless-2a5e2105580c4916b25313c6a7518aa8`.
  Four fixture/presentation-settling assertions failed. The course now waits for
  actual presentation updates after facing/style changes, checks unsaved accepted
  state independently of initialization's `last_result`, and uses a non-logging
  Unicode font selection check.
- Intermediate independent headless/cold reader:
  `ph-hud-headless-3cb892f8838340e09803c6803d8c0f75` (127 +15 passed).
- Intermediate independent rendered/cold reader:
  `ph-hud-rendered-b4d31040c96a4643a66d52a954b0d1bb` (139 +17 passed).
  These establish the geometry/input course; later tiny presentation/cache changes
  have fresh focused evidence below, not assumed coverage from these old hashes.
- Initial mod run: `ph-hud-rendered-985582e37d34447fa2d9e6fd6f5baa76`.
  One fixture comparison serialized JSON integers and decoded floats differently.
  The comparison now checks the actual numeric placement vector; provider,
  override, invalid-capacity/nonfinite and notice assertions already passed.
- Headless hand/cache follow-up:
  `ph-hud-headless-badc7d22b73b4ee88aae8878a1423590` (132 +15 passed).
  1,000 steady HUD updates took 39,631 μs with no extra asset decode, node
  reconstruction or effect-detail rebuild; this is a measurement, not a budget.

## Reproducible commands and human route

Use PowerShell 7 (not assumed on PATH):

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage review -Interactive'
```

This opens the ordinary PH entry directly with disposable storage, without first
running a qualification course. The same ordinary entry is verified by `review`
and `check`; `-Interactive` leaves it open for walking/review. Current focused
machine commands are `-Mode headless -Stage check`, `-Mode rendered -Stage check`
and `-Mode rendered -Stage mod`; check includes its own cold reader, and mod
includes invalid-policy publication rejection. Each invocation uses a new isolated
root and records exact source identity. The retired `review_room.ps1` forwarding
route is not used or advertised.

Human comparison: look around and check north/east/south/west; use 1–4 and [ / ]
for modes; Z switches the actual hand; X draws/puts away the weapon; H opens exact
vitals/effects. Escape returns from details. Pause → Settings → View and HUD exposes
Minimal/labeled, independent crosshair/compass, HUD pixelation and UI size. Resume
and compare. F7 changes the existing HUD preference. Save, return and load to check
the rebuilt current cues and fresh load-result text. Existing inventory and normal
recovery routes remain available. Physical controller behavior is not claimed
from synthetic input.

## Remaining gates

- User visual acceptance of these current captures and ordinary play.
- Real MAGIC-010 effects, breath gameplay, authorized detection and other missing
  providers remain pending; their controlled display checks do not deliver them.
- Full IMP-026 discovery/maps, whole PH-22, parent/joint IMP and milestone gates
  retain their existing status.
- Comprehensive checks, broad regression/stress/corpus/platform matrices and
  Windows debug/release exports are **deferred, awaiting explicit user instruction
  and specific scope authorization**.

Cleanup and final end time are recorded with the final run ledger below.

## Final focused results and freshness

| Command scope | Report root under `main_project/tests/.runs/` | Result |
| --- | --- | --- |
| Headless HUD + independent cold reader | `ph-hud-headless-5370c4ae91d84d32abf327957918755b` | 134 +15 passed |
| Rendered HUD + independent cold reader | `ph-hud-rendered-daed44948a1748d6864248fc9c27d1d9` | 148 +17 passed |
| Rendered mod override + invalid-policy process | `ph-hud-rendered-d83024b161f94bc8a71ee549e4a4291f` | 21 +2 passed |
| Standalone invalid-policy rejection | `ph-hud-rendered-2774a62cc3be400d87fb5cb3e8924aea` | 2 passed; mod and loose contributors both attributed |
| Headless actual PH door activation | `ph-hud-headless-10bb19414d644c42b121856b92a67d76` | 14 passed; real capsule walk, stock click, owner semantic key/target and finite repeat merge |
| Rendered actual door / packet retirement | `ph-hud-rendered-ff4d50ecaeea4034a9c8a2f9516e0a4d` | 18 passed; last actor packet freed at scope retirement |
| Fresh headless native rebind / packet retirement | `ph-hud-headless-98817d0ac3734604a52b2bb5e137cde0` | 135 +15 passed; new scope builds a fresh view and current facts |
| Headless Status priority / real door | `ph-hud-headless-72640143d13b4053b44ee6227f656b2b` | 17 passed |
| Rendered Status priority / real door | `ph-hud-rendered-1b2999ecbcd14987b20fa3e5eae48811` | 20 passed |
| Final headless shortcut/door + controlled display boundaries | `ph-hud-headless-6de6df87b4d146e79f2ff0fc6d9c17a7` | 26 passed; request sequence unchanged, bundled effect icon retained |
| Final rendered shortcut/door + controlled display boundaries | `ph-hud-rendered-0c6fbf0b6526476ba5a7f72dae7c300c` | 30 passed; current captures and packet retirement checked |

The last two fixture-only changes separate invalid-policy setup from whole-view
registration and report only compact rejection diagnostics. They do not change
the earlier successful live/reader course. The first combined invalid process
(`ph-hud-rendered-2cd2ab631cae4bb9a2c59127017a5f4b`) correctly rejected invalid
content but failed a fixture expectation that a fresh factory could still be
registered after saved-profile startup had sealed registration. The corrected
invalid course uses the stock view, testing invalid policy independently; the
successful mod process separately proves replacement registration and targets.

The first door-feedback probe (`ph-hud-headless-754318fb612446c9a831670482fa67fb`)
found no visible door at the initial cave position. Its corrected course reuses
only the maintained actual-capsule walking helper to reach source cave door
`placement-00001/record-00091` from ordinary Explore PH. It runs no door matrix,
does no teleport and fabricates no successful activation.

A final lifetime inspection tightened retirement from hiding the old canvas to
freeing it, releasing its last actor packet and custom-view references. Fresh
rendered retirement and headless native-rebind evidence follows below. Prior
active-play captures remain visually applicable; the retirement-only change
cannot alter their active drawing. No prior hash is represented as this new one.

Steady-path measurements in the complete published composition: 1,000 unchanged
HUD updates took **37,140 μs headless /38,715 μs rendered** (37.1/38.7 μs each),
without extra image decoding, node reconstruction or effect-detail rebuild.
Initial full composition preparation was **24.15 /24.18 seconds** respectively;
the pre-change capture prepared in **24.87 seconds**. These are observations on
this machine, not budgets or proof of a speed improvement. Full composition was
used instead of a tiny standalone catalog. No competing demanding job ran during
the measurements.

Inspected captures include ordinary Minimal, yellow mode and hand notices,
enlarged sampled 4:3, resized dock, exact details, controlled zero-magicka/breath/
effects, east-facing native reload, preserved explicit labeled/no-crosshair
settings in a new process, and mod placement/policy. The rendered course clicks
the displayed native Close button in the enlarged sampled/docked case and checks
no world activation/attack behind it. Frame-pre-draw checks detect no old labeled
HUD flash during Minimal reveal. Only controlled effects/breath/zero capacity
captures claim controlled boundary behavior; real Jump changes CHAR fatigue.

The final Status routing refinement stays inside the existing priority batch;
fresh focused headless/rendered shortcut/door checks are recorded with cleanup
below. Earlier native-load and settings evidence remains applicable to those
unchanged owners; their exact previous input hashes remain in each run.

Final contract inspection also preserved bundled image effect icons in Minimal
and separated notification sequence contexts from MOVE's gameplay request IDs.
The final interaction course includes the controlled disclosure/icon/zero-capacity/
breath checks and explicitly verifies that Info notices leave gameplay request
sequencing unchanged. These changes introduce no SAVE field or RNG draw.

Rendered logs contain the existing Windows root-certificate-store error; the
runner allows exactly that known startup diagnostic. No SCRIPT ERROR or other
engine error is accepted as a passing result.

## Reviewed captures

![Ordinary Minimal HUD](../../../main_project/tests/.runs/ph-hud-rendered-0c6fbf0b6526476ba5a7f72dae7c300c/hud-interaction.png)

![Real stock activation notice](../../../main_project/tests/.runs/ph-hud-rendered-0c6fbf0b6526476ba5a7f72dae7c300c/hud-real-interaction.png)

Additional inspected captures in `ph-hud-rendered-daed44948a1748d6864248fc9c27d1d9`:
`hud-hand-notice.png`, `hud-mode-notice.png`, `hud-enlarged-sampled.png`,
`hud-resized-docked.png`, `hud-details.png`, `hud-controlled-boundaries.png`,
`hud-loaded.png`, `hud-cold-explicit-choice.png`. Mod placement/policy is captured
in `ph-hud-rendered-d83024b161f94bc8a71ee549e4a4291f/hud-mod-overrides.png`.

## Cleanup and final consistency

All owned jobs returned before cleanup; the ordinary non-elevated engine inventory
was empty. Compacted **20 explicitly named task-owned roots**. Verified recovery
archives preserve **210 unique runtime input/state files**, then removed their
**8,896,946 logical bytes** from isolated user/roaming directories. Reports,
identities, fixtures, logs and reviewed captures remain at their original paths.
The accidental full-catalog rejection report is archived byte-for-byte in
`rejection-full.zip`; its original JSON paths now contain compact checks and
diagnostics plus the original hash/archive pointer. No copied build/export was
created or retained. No unrelated historical tree or external data was cleaned.

Independent post-cleanup verification checked **210 archive entries, 242 retained
evidence hashes and 858 final runtime input hashes**, including the two final
independent headless/rendered courses. See
`main_project/tests/.runs/ph-hud-cleanup/cleanup.json`, `cleanup-extra.json` and
`final-verification.json`. The project import generated 56 unrelated UID sidecars
for preexisting scripts; none were referenced by current source/scenes/content.
Their exact contents/hashes were preserved, then only those generated sidecars
were removed. Intended new-script UID sidecars remain. No allocated-space saving
is claimed. This cleanup performs no new qualification or export.

Final consistency: **22** added/current HUD documentation links resolved;
`git -c core.safecrlf=false diff --check` passed. User work was preserved and no
commit, push, branch change, comprehensive checkpoint or export was performed.

Implementation and focused delivery completed **2026-12-05 12:14:09 EST (UTC−05:00)**;
elapsed **62 minutes 21 seconds**. User visual
acceptance and the explicitly deferred provider/parent/comprehensive gates above
remain pending.
