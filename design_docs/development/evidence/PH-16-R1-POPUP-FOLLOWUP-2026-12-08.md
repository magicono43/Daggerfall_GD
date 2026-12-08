# PH-16 R1 — blocked admission and popup follow-up, 2026-12-08

Started **10:20:32 EST (UTC−05:00)**; estimate10–20 minutes. The user invoked
fast-ui-polish and supplied a DFU enemy-warning screenshot. Requested blocked
Rest show only a warning over gameplay, partial-hour counters not round up, and
informational popups close from outside clicks/ordinary input. The user then
clarified that DFU uses a full game hour even for a tiny deficit such as +2
fatigue. Preserve the approved hourly recovery mechanics.

Initial tree was clean at `5776fb73c344a78b33c32b3e34dae62d177a1ea0`.
Used `.agents/skills/fast-ui-polish/SKILL.md`. Changes remain uncommitted. External
classic data, screenshots and reference source were read-only.

## Delivered scope

- Stock Rest queries all three modes before presenting choices. With no eligible
  mode it creates an information-only `rest-blocked` layer over current gameplay,
  keeping the normal HUD and omitting rest art, counter and black backdrop.
  Reasons retain configured numeric priority/stable identity. A recovery veto
  specific to heal-until does not suppress independently eligible Loiter/timed
  choices. No new boolean safety cache or authority bypass was introduced.
- Fresh left/right/middle clicks anywhere and ordinary typing keys dismiss
  informational/rest-result popups. Their input is consumed, and the existing
  neutral-input handoff prevents the same click/key from attacking or moving.
  Echoes/releases/modifier-only input do not dismiss; wheel/navigation remain
  usable for long text. Numeric editing and required technical settlement keep
  their explicit controls; the latter cannot be abandoned by outside clicks.
- The healed counter explicitly floors actual elapsed game milliseconds to
  completed hours. No recovery, Medical, clock, progression or SAVE owner changed.
  Zero/subhour sleep shows0; a small deficit healed at an actual full game hour
  shows1. This preserves the user's corrected expectation rather than displaying
  a false0 for a committed full hour.
- Baseline generic warning text is "There are enemies nearby." in the normal
  replaceable policy/text catalog. No hidden opponent identity or location is
  exposed. Processing/dismissal callbacks release on rebuild, close and retire.

Files: `scripts/ui/rest_view.gd`, `scripts/session/session_shell.gd`,
`content/time/rest.json`, `content/text/rest.csv`, `tests/ph_rest_cases.gd`,
`tools/verify_ph_rest.ps1` under `main_project/`, plus this evidence, the rest
contract, task progress and cleanup ledger.

## Focused source evidence

Pinned read-only DFU source under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`:

- `DaggerfallUI.cs`, `dfuiOpenRestWindow` case: nearby-enemy check shows message354
  before pushing the Rest window. Grounded/swimming checks follow there too;
  this task did not introduce new grounded/swimming gameplay rules.
- `UserInterfaceWindows/DaggerfallMessageBox.cs`: `ClickAnywhereToClose` property
  and `ParentPanel_OnMouseClick`, including top-window and presentation-time/
  fighting filters. This implementation uses fresh scoped input, repeat/release
  rejection and neutral-input quarantine rather than copying DFU's global input.
- `UserInterfaceWindows/DaggerfallRestWindow.cs`: ShowStatus uses totalHours for
  full rest; TickRest accumulates ten-minute segments before incrementing a full
  hour and invoking TickVitals. Source evidence agrees with the user's corrected
  small-deficit/full-hour observation. No original executable comparison or live
  DFU runtime qualification is claimed; no DFU code/images were copied.

## Verification and remaining gates

New `-Stage followup` uses actual Explore PH entry and current NPC/CHAR/COMBAT/
MOVE/TIME services. Controlled inputs are disposable storage/seed, one hostile's
physical position, isolated full-pool/one-point-deficit setup, and explicit guard
failure/restriction probes. Actual input events exercise admission and outside
click/key handling. An independent simulation hold protects only fixture body
restoration so a newly sensed enemy cannot correctly retain pursuit and invalidate
the later intended-safe setup. The initial failed fixture run is retained at
`ph-rest-rendered-892b14aa1bbc441783989812fca56ef4`; its failure led to that explicit
fixture isolation, not weakening pursuit memory or treating its result as passing.

Final checked scope includes denied admission with unchanged clock/pools/practice,
normal gameplay/HUD behind refusal, no rest choice/counter, outside dismissal,
fresh safe reopening, real subhour0/full-hour1 and Medical0/1, zero-time healed0,
ordinary-key/right-click consumption without attack, independently eligible
alternatives, numeric-entry retention and required-settlement recovery retention.

| Focused check | Result and root under `main_project/tests/.runs/` |
| --- | --- |
| rendered followup | **50 pass**; `ph-rest-rendered-d32937ab76694bd88ec164c1dce26435` |
| independent headless followup | **45 pass**; `ph-rest-headless-234678144daf4ab1917a7ce98362a035` |
| directly affected rendered polish handlers | **56 pass**; `ph-rest-rendered-85ae9dd4ac5f470d96c0fbcc0a514381`, including typing, scrolling, focus, mapped Confirm and scale/resize |

All three runs used the same final runtime/input source snapshot. Every run
preserves `source-identity.json`, fixture, engine/stdout/stderr and assertion
results. The launcher rejects source drift, wrong stage, nonzero exit, failed
assertions and script errors; only the known root-certificate-store environment
diagnostic is excluded. Current viewport captures were reviewed in the rendered
followup root: `rest-blocked-gameplay.png`, `rest-healed-subhour-zero.png`,
`rest-healed-whole-hour-one.png`. These are authentic production views with the
explicit controlled fixture inputs above, not physical-device or human acceptance.

Whitespace and new documentation links pass. No time/recovery/native owner code
or persistence schema changed.

Focused interactive reproduction (omit `-Interactive` to finish automatically):

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_rest.ps1' -Mode rendered -Stage followup -Interactive
```

Human visual/device acceptance remains with the user. Broader rest/regression/
SAVE matrices and Windows debug/release exports remain **deferred, awaiting
explicit user instruction and authorization**. No parent/milestone or prior
missing real-owner integration gate is closed.

Compacted **5 exact owned inactive roots** after all launchers returned and an
ordinary non-elevated engine/decoder inventory was empty. Removed54 disposable
files /3,337,320 logical bytes after verifying30 archived unique-input members
and57 retained evidence hashes. Reports, original failed fixture, source/fixture
identities and captures remain:67 files /1,212,964 logical bytes, excluding the
small shared ledger. Allocated storage was not measured. No copied project/full
build/export existed. Exact containment/no-reparse checks, manifests and verified
ZIPs guarded removal of isolated user/roaming/local trees. Earlier/unrelated roots,
shared caches, real player storage and external/reference data were excluded.
Audit records: `main_project/tests/.runs/ph-rest-popup-followup-dev/{owned-roots,cleanup-verification}.json`
and per-root `rest-compaction.json`; review surface in `changed-files.txt`.

Finished **10:29:59 EST (UTC−05:00)**; elapsed **9.5 minutes**. Requested bounded follow-up is implemented and checked; human acceptance and listed deferred gates remain open.
