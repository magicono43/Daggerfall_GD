# PH-27 physical spellbook follow-up · 2026-12-13

[Assignment](../handoffs/PH-27-PHYSICAL-SPELLBOOK-WORKFLOW-FOLLOWUP-PROMPT.md) ·
[original delivery](PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md) ·
[independent review](PH-27-PHYSICAL-SPELLBOOK-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md).
Clean start at `f680da6`. Only the review and handoff followed `51d8820`.
Work below uses uncommitted changes and the delivered Inventory,
ITEM, MAGIC, CORE, WORLD and native owners. The original data provenance,
learned-list behavior and DFU differences stand. No new shipped definitions.

## 1. One opening

In ordinary Explore Privateer's Hold, a one-shot observer of the synchronous
gate change activated the same Misc → Use starter row before publication.
Both calls succeeded. Two extra windows and holds became one extra window
and hold after Back. The repaired shell owns a guard only through a synchronous
open or explicit retry, including release of the recovery hold. The stack
reserves the requested child, validates after gate callbacks and checks
publication before returning. Failure withdraws only that child. Gate delivery
stays synchronous. Nested Use returns `opening` without a second notice.

The repaired probe saw one success, one rejection, one additional child and
hold, then zero extra after Back. The same row regained focus. Interruption
by closing Inventory, a separate window during publication, a WORLD custody
move, live selector retirement, retirement inside acquisition and late
callbacks all have focused checks. In a mod-expanded grid the carried scroll
returned at 19 logical pixels. The ordinary stock list fits at offset zero.
F and Sheet still open directly. Selecting Fire Dart through Sheet → Inventory
→ Spellbook readies and returns to gameplay. Failed Ready after dropping the
last book keeps the chosen entry and reason.

## 2. Inventory refusals

The old popup wording and `unavailable_owner` checks were obsolete. A first
controlled setup failed earlier because its bronze extension lacked current
visual and physical mappings. The fixture explicitly copies its existing
steel baseline into those test-only maps. With publication working, the
unbound player returned `stale_session`. CHAR now declares the controlled
player, and a mismatched actor still fails. The small stage shares the actual
`ui_cases()` branch. Both scenario inventories pin the same seven checks.

A carried unsupported item returns `unsupported_use` and displays “This item
has no available use action.” The classic and customized layouts block other
controls until dismissal and preserve custody. The customized inline status
does not repeat the popup. An initial rendered fixture did not open Inventory.
The fixture checks setup and uses viewport mouse dismissal. The focus
investigation below supersedes the interim forced focus return.
The first rendered smoke passed the Use checks but failed
an unrelated expectation of repeat success after equipment delivery. The UI
acknowledges immediately. Repeating the row before repaint must reject with
`stale_item`, preserve committed state and submit only one sound. No equipment
owner change. The smoke launcher now excludes historical `.checks` from its
copy and reports its own root up front.

## 3. Replacements and recovery

The package-attested Inventory has its own buttons and no local feedback.
The replacement selector has custom presentation and controlled failures.
Together they reproduced stale submissions after Back and repaint, a missing
provider name, “Leave” surviving fallback, a refusal visible only later in
Pause, and a view left allocated without recovery after failed `open()`.
PH preflight required the native-capable binding even on fresh entry.

The [Inventory contract](../ITEM_EQUIPMENT_CONTRACT.md) scopes row callbacks
to render and navigation generations. [Selector recovery](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md)
uses a fresh replacement, checks the same layer/session, actor, typed item,
revision, context, container and template through the owners, and keeps only
those eight facts for a live physical retry. The buttons capture the recovery
ID. Cancel, retry and retirement release the packet. A stale retry uses one
Inventory notice or a scoped OK message. No replay in Pause. Native SAVE
contains current ITEM and MAGIC facts, never the layers, callbacks, retry or holds.

The mod course adds profiles including one with its default action disabled. The distinct
test template `dfu-item-141` supplies ordinary properties to a fixture-only
declared book. Enabled MAGIC policy rejects that template despite a carried
`dfu-item-132`. Disabled policy allows the distinct declared action. The
replacement course checks factory rejection and failure after the view has
opened a child. Cancel and explicit built-in retry preserve the origin.
Reviewed captures show the provider, the refusal, the edited “Leave” and the
shipped “Exit” on fallback. The next ordinary opening restores the edit with
unchanged locked mod order. The writer and separate reader cover a closed
window save and exact restored book and knowledge. Live retirement is
independent evidence.

## 4. Work comparison

Godot 4.7.2.stable.official.ed1daf0bf on Windows, 60 FPS cap, fixed 32 zero
bytes, DATA opening clock, Explore PH, stock definitions, 16 carried records
and 38 learned entries. A simulation hold stabilizes the gameplay facts.
Compare headless **00 → 24** below. The three ordinary paths ran before the
deliberately failing reentry in 00. The review at `51d8820` is corroboration.
The new control is the measurement baseline. Rendered 26 independently agreed.

| Route, before → after | Selector builds | Rows | Quote slots | Synchronous Inventory invalidations | Covered redraws | Inventory redraws on Back |
|---|---:|---:|---:|---:|---:|---:|
| Inventory Use | 1 → 1 | 38 → 38 | 38 → 38 | 1 → 1 | 0 → 0 | 1 → 1 |
| F from gameplay | 1 → 1 | 38 → 38 | 38 → 38 | 0 → 0 | 0 → 0 | 0 → 0 |
| Fresh repeat Use | 1 → 1 | 38 → 38 | 38 → 38 | 1 → 1 | 0 → 0 | 1 → 1 |

The bounded fixture samples generations around submission, settling and Back.
The first Inventory generation change expires callbacks before any redraw.
Three idle frames gave zero Inventory changes. Across 40 visible frames the
quarter-second polling accumulator reset twice in each run. Neither generation
changed and the list stayed in place. The repaired probe also checks row array
identity. Both physical routes returned focus. The book, knowledge, pools,
practice, clock and casting state remained unchanged. The matched sample
invokes the focused row's pressed signal synchronously. The separate rendered
courses drive viewport controls for pointer, focus and dismissal.

Ordinary physical Use adds two ITEM and MAGIC source checks, after synchronous
acquisition and after publication. Each captured row adds two generation
values. Enabled access still checks carried records against allowed templates.
Building entries and quote slots still scales with learned count. Inventory
still projects and sorts on return. A replacement gets a fresh instance and
an extra check after binding. Recovery checks browse availability on failure
and reads one shipped UI profile on explicit fallback. No new idle polling,
startup catalog, cache or saved receipt. The counts establish neither latency,
FPS, successful quotes nor scaling at other populations. The extra validation
and replacement allocation costs remain untimed.

## 5. Implementation skill

Using the skill-creator workflow, added the public result, reason and handoff
check once beside the signature bullet in the [project skill](../../../.agents/skills/implement-increment/SKILL.md)
and matching user-profile copy. Both SHA-256 prefixes changed from
`0401DE6C6CEEA0` to `36AC6D37C5B1D5`. Both passed `quick_validate.py` with
disposable PyYAML 6.0.3, byte parity, placement and project-reference checks.
No change to discovery, other skills, AGENTS, performance guidance, profiling
tools or the Point 7 rubric. No fifth trial.

## Evidence and reuse

Run `& ./main_project/tools/verify_magic_selection.ps1 -Mode <mode> -Stage <stage>`
from the repo root. Mode is in the root name. Stage names below omit the
`item-use-` prefix except for plain `item-use`. The two smoke roots use
`& ./main_project/tools/review_inventory.ps1 -SmokeTest`. Each exact name
is relative to `main_project/tests/.runs/`. See `result.json` in the root
or `project/tests/.runs/review/result.json` for smoke. Native has both
`item-use-native-result.json` and `item-use-reader-result.json`.

| # | Root | Stage and outcome |
|---|---|---|
| 00 | `magic-selection-headless-9476fe984263431a84aeb370480a07b8` | opening control, three reentry failures in 35 |
| 01 | `magic-selection-headless-c57e587bd3224e0f9298fab9846eb57b` | opening, parse failure in new reservation flag |
| 02 | `magic-selection-headless-3d079d4037b540dcaf327dd72adb3e49` | opening, 47 passed after typing the flag |
| 03 | `magic-selection-headless-b8b18bb8cf3b4f288795ad86c6e6c96d` | refusal, bronze fixture publication failed |
| 04 | `magic-selection-headless-a62c14d2241b43588e5cf477013a9fbc` | refusal, reproduced stale binding |
| 05 | `magic-selection-headless-28058168f22745a9aafa73996b02f024` | refusal, 27 passed |
| 06 | `verification-rendered-8c4a22bcb7684bb4be716d7718bae513` | smoke, 210 of 211 passed, stale equipment expectation |
| 07 | `verification-rendered-3e963e75ee33416abdf1b4af164f616a` | smoke, 212 passed |
| 08 | `magic-selection-headless-bc72ce47554e4b838383142a5f7d20ca` | replacement, preflight caught missing native binding |
| 09 | `magic-selection-headless-9d383bd073374494ba6813a61580b002` | replacement, reproduced ten failing assertions |
| 10 | `magic-selection-headless-a0ff94ed9a4748deb53ccd741b6132ae` | replacement, 59 passed |
| 11 | `magic-selection-headless-a50de7bd752c46998feac0a9be7b4c70` | mod, 40 passed |
| 12 | `magic-selection-headless-ff6ea31f79ac4bc194b0d0846b148a57` | item-use, 72 passed |
| 13 | `magic-selection-rendered-32d119709d3642c88675ab1543380ab9` | item-use, 73 passed, reviewed stock capture |
| 14 | `magic-selection-rendered-55fb3039212a457dbf3b9b616201e89c` | replacement, 63 passed, four reviewed captures |
| 15 | `magic-selection-headless-389a58a932704506a87fbbb4e1319dd5` | native, 16 writer and 19 fresh reader passed |
| 16 | `magic-selection-headless-a383d398ed464c7d901da59a80d07fd8` | refusal, 27 passed |
| 17 | `magic-selection-headless-ccf1f9d53b0d478b93d4d7eaf6f47236` | mod, 48 passed including scroll and retirement |
| 18 | `magic-selection-rendered-583ca6daf37e4119a53fa12d183aab06` | refusal, Inventory setup failed |
| 19 | `magic-selection-rendered-410b8132f2094a47979e9a54d9e68248` | refusal, 27 passed with viewport dismissal |
| 20 | `magic-selection-headless-513f48988c054754a11b883afa0dc395` | replacement, 72 passed including F and Sheet |
| 21 | `magic-selection-headless-048c563d2ec94607af466d79eb0f9632` | refusal, 27 passed including single notice |
| 22 | `magic-selection-headless-26a8cca93fc34beb9d7846e8dbc9d04e` | mod, 48 passed |
| 23 | `magic-selection-rendered-a138b675ad61489f86939abe80cf67e9` | replacement, 76 passed including F and Sheet |
| 24 | `magic-selection-headless-db5bd4a8896147b498fc53c3422c4143` | opening, 48 passed, matched comparison |
| 25 | `magic-selection-rendered-81b2de8ab6de40a69e0eea5240b371a7` | opening, Inventory setup failed |
| 26 | `magic-selection-rendered-4c1e5ce427be44148f0e1400907ce78a` | opening, 48 passed with explicit focus setup |

Each magic run retains its fixture, `source-identity.json`, stage report and
logs. The engine SHA-256 is
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
The 662 captured runtime and test files in 00 and 26 differ only in the six
production scripts, physical fixture and magic launcher. Both use identical
hashes for the nine tracked classic inputs, native storage and media. Run 26
SHA-256 prefixes identify session shell `BC095F0848789E`, window stack
`D24CD3FB2E8051`, physical fixture `8E027EF86AEDDC` and launcher
`C67CA3F4A33E35`. The controlled `inventory-use-v1` stage also tracks six
equipment dependencies including `item_equipment_cases.gd` at `7C939DAB242A00`
in 21. Rendered used D3D12 with Intel UHD 630. The runner permits the known
headless Windows root certificate store diagnostic. No shipped DATA resource
or inventory-count change.

- Runs 12–15 used `physical-spellbook-v1` before final recovery checks,
  duplicate inline notice suppression and additional probes. Successful
  stock routes, Ready, native snapshots and the reader do not depend on
  those changes. Keep their own identities. The original delivery counts
  are historical. The native reader ran in a fresh process in this task.
- The smoke in 07 covers the classic popup and adjacent equipment behavior.
  Later row validation, refusal and provider changes have direct checks in
  12–14 and 19–26. Run 19 covers customized pointer dismissal. Run 21 adds
  an explicit inline-duplication assertion. Runs 20–24 have the same
  production code as 26. Adding a row identity probe and recording rendered
  setup did not change provider, input-handler or persistence behavior.
- The initial rendered failures in 18 and 25 occurred before Use. The
  interim reruns explicitly reconciled focus before the first input and
  recorded no prior focus hold. See the focus investigation below. Run 13's
  `physical-book-from-inventory.png` and 14's `replacement-edit.png`,
  `replacement-recovery.png`, `replacement-fallback.png` and
  `replacement-refusal.png` were visually reviewed.

After child exit, checked activity, containment and reparse points for these
roots only. Preserved smoke failure evidence and verified recoverable input
archives before removing inactive payloads. The launcher removed 228,559,428
logical bytes in 07. Local compaction removed 235,456,540 more, including the
failed smoke copy and caches. All 27 receipts verified. No copied builds
retained. See `ph27-compaction.json` in each root, `REVIEW-COMPACTION.json`
in 07 and `main_project/tests/.checks/ph27-workflow/` for parse logs, exact
root list and retention summary. Removed the temporary validator wheel.
Global storage unmeasured.

## Focus investigation · 2026-12-13

**Confirmed fixture issue.** Both setups could submit B as soon as the
session was ready, even with application focus still blocking gameplay.
The direct equipment check also ignored the input handler's return value.
The interim unconditional `focus_changed(true)` could mask a failed focus
return. The earlier logs cannot establish what owned focus in runs 18 and
25. They show the same symptoms as the controlled interruption. In 18 both
input and simulation were already blocked despite the missing Inventory.

The [shared test helper](../../../main_project/tests/inventory_input.gd)
records Windows focus, requester holds, input and simulation eligibility,
queue length, delivered edges and active window. It waits up to five seconds
for the native transition and checks input eligibility before sending a
fresh B. An unavailable desktop or remaining blocker stops setup with the
state recorded. It never clears a hold, forces foreground ownership or
retries the input. The initial focus probe used both B paths on the PH
session. The final checks exercise each original fixture in place.

Use `& ./main_project/tools/verify_magic_selection.ps1 -Mode <mode> -Stage <stage> -CheckFocus`
with the two stages below. In rendered runs a short-lived Windows Forms
window in the launcher took focus. The fixture waited for the Godot window
to report loss and return. In both runs `desktop-focus.json` confirmed the
other window received focus. Headless runs deliver application notifications.
The separate overlap check uses application notifications in both modes.

| Stage | Headless | Rendered | First fresh B |
|---|---:|---:|---|
| `item-use-refusal` | 31 passed | 31 passed | Direct handler accepted, customized Inventory opened |
| `item-use-opening` | 52 passed | 52 passed | Viewport and physics dispatch opened stock Inventory |

Both routes lost input and released mouse capture on Windows. While unfocused,
B opened no layer and queued or delivered zero actions. The direct handler
returned false. Focus return restored the original holds and mouse capture
without replay. Simulation resumed in the controlled case. PH retained its
independent simulation hold. Fresh B delivered one action. With Inventory
open, a second focus cycle preserved its layer and hold. This matches
[CORE-016](../../design/systems/CORE/CORE-016.md) and
[MOVE-001](../../design/systems/MOVE/MOVE-001.md). No game focus defect
reproduced. Gameplay code and the existing focus policy are unchanged by
this investigation. Keyboard events were simulated.

| Root under `main_project/tests/.runs/` | Evidence |
|---|---|
| `magic-selection-headless-a51dbfc7bcf94cde9bf27905c9a0f1e9` | Initial PH focus probe, 14 passed |
| `magic-selection-rendered-5757348d1e0a41d5b3a35b34a451497d` | Minimize failed to cause window focus loss |
| `magic-selection-rendered-da5581b5b68242229b987dd64e3e6d27` | Bounded minimize retry, still focused, setup failed |
| `magic-selection-rendered-071a7bea375b4883b6571030433b0048` | PH probe with separate foreground window, 14 passed |
| `magic-selection-headless-eff2ab4869ed4be791e32409487032ec` | Final refusal, 31 passed |
| `magic-selection-rendered-da98096700f44ea2a5db69bca7efe581` | Final refusal, 31 passed |
| `magic-selection-rendered-cd43ad55a9ce4a0b835e2d7f21cd9795` | Final opening, 52 passed |
| `magic-selection-headless-a0e5a81d9f3344a483e65d2b94db5163` | Final opening, 52 passed |

The first four runs used the temporary `item-use-focus` stage. Neither
minimize attempt counts as evidence of focus loss. In the successful native
probe, Windows foreground samples independently agreed with Godot. The last
four runs use the maintained switch and the same engine, nine classic inputs,
seed and clock as above. Per-stage headless and rendered manifests match.
Current SHA-256 prefixes are `7F8CE699257A` for the helper, `420438CE7B04`
for equipment, `0DFADE6BA4E1` for physical spellbook and `1331510FC15B`
for the launcher. The runtime files match run 25. The earlier changes since
18 in the session shell and Inventory concern spellbook opening and feedback
after Inventory entry. The application notification, gate and action input
sources match both failures. The fixture change affects initial B delivery
only. Earlier Ready, replacement, performance and SAVE observations retain
their recorded scope.

All eight launchers exited. Activity and path checks preceded cleanup.
Verified 72 recoverable inputs in `focus-inputs.zip` archives, then removed
102 disposable files totalling 4,048,144 logical bytes. Retained all reports,
logs, identities, per-run `focus-compaction.json` and the scoped record under
`main_project/tests/.checks/ph27-focus/`. No copied builds or global scan.

## Scope remaining

Custom Inventory callers must capture the two generation fields when building
rows. The view registration signatures did not change. The provider tests use
controlled, registered code and real owner checks. They do not qualify arbitrary
script runtimes. Input is simulated. Physical keyboard, pointer and controller
feel remain for personal review. Other item families, broader UI changes,
parent or milestone completion and user acceptance are outside this delivery.
Comprehensive verification and Windows debug and release exports remain
**deferred, awaiting explicit user instruction and authorization**.
