# Status information — focused delivery, 2026-12-08

The user requested DFU-style Status: a first summary popup, a second health
popup over it, then dismissal, using available facts and hooks for future systems.
This explicitly authorizes the bounded implementation and proportionate checks.
Used `.agents/skills/trace-dfu-behavior/SKILL.md` for the focused source trace.
Started **10:36:01 EST (UTC−05:00)**; scope estimate20–35 minutes.
Initial tree was clean at `e575745171d61d73f72e970f8e4df96824fef556`.
Changes remain uncommitted. Reference/classic/base data and supplied screenshots
were not modified. No library, native adapter or mod runtime was introduced.

## Result and source mapping

Default binding is **H**, as documented in
[INPUT_DEFAULTS](../INPUT_DEFAULTS.md) and implemented in
`main_project/scripts/input/action_bindings.gd`. It remains remappable. Status
now routes to the two-page informational view. Exact vitals/effects remain
reachable through the existing Pause → Vitals and effects handler and effect/
overflow controls; maintained HUD caller tests use that current route.

The [Status contract](../STATUS_INFO_CONTRACT.md) records actual ownership,
callback formats, failure semantics, configuration, record purposes/releases
and current SAVE limits. This is a scoped CORE-018/UI-001/002/003 contribution;
it does not accept full PH-22, future LAW/MAGIC/region systems, native SAVE as a
whole or a parent/milestone gate.

Read-only pinned DFU1.1.1 source:

| Source | Evidence and recreation mapping |
| --- | --- |
| `Assets/Scripts/Game/GameManager.cs`, Status action completion; `DaggerfallUI.cs` `dfuiStatusInfo` dispatch / `DisplayStatusInfo` | Creates summary using TEXT.RSC22, adds health box through `AddNextMessageBox`, assigns current Status binding as ExtraProceedBinding. Existing approved project shortcut arbitration supplies the trigger; UI snapshots facts instead of executing classic macros. |
| `DaggerfallUI.cs`, `CreateHealthStatusBox` | Healthy text18, poison117, disclosed/incubation-over disease messages, non-waiting poison tests. The future actual MAGIC owner must publish player-facing knowledge. Full HP alone does not establish absence of disease or poison. |
| `UserInterfaceWindows/DaggerfallMessageBox.cs`, next-message/ClickAnywhereToClose flow | Summary remains visible behind health; fresh click/key proceeds and then closes the complete chain. Repeats/releases cannot skip pages; navigation/scroll reads long text. |
| `Assets/Scripts/Utility/MacroHelper.cs`, `%cn` CityName, `%crn` CurrentRegion, `%ltn` LegalReputation, `%tim` Time | Classic status expands current geography, calendar and legal state. No regional reputation arithmetic/default common-citizen value was copied into UI. Current WORLD/TIME projections replace source macros; missing LAW stays unknown. |
| `Assets/Scripts/Utility/DaggerfallDateTime.cs` | Fixed calendar and weekday/month presentation, classic start13:30 4 Morning Star3E405. Existing project TIME is authoritative; UI uses its actual decoded fields and replaceable labels. |

This is static source evidence, not original-executable/live DFU parity testing.
No DFU source or image bytes were copied. The existing external classic font,
parchment and click-sound infrastructure supplies rendering. Stock English
presentation data is explicit and replaceable; no new licensing dependency.

## Actual capability and integration limits

- WORLD supplies current stable visit location through a new narrow identity
  projection. DATA maps the actual `packs/classic#place-04310` to Privateer's Hold.
  Region display is not invented from a source path; a future WORLD status owner
  can supply current player-facing location/region names.
- Actual TIME calendar supplies clock/date; no wall/system clock. The first
  popup presently shows Privateer's Hold, real date/time and unknown legal standing.
- CHAR supplies current pool values. There is no production disease/poison status
  provider or LAW standing provider in this composition. The second popup says
  disease/poison status is unknown and shows current pools. No fake healthy/legal
  provider is shipped. Controlled tests demonstrate healthy/poisoned/legal hooks
  separately and are not production gameplay qualification.
- Optional declared `status_section` services belong to WORLD/location,
  LAW/legal or MAGIC/conditions. Current provider/version/session/actor/content,
  callback errors, malformed facts and synchronous retirement are checked.
  Invalid declarations fail readiness; absent/failed reads cannot become healthy
  or lawful facts. Read-only projections retain no gameplay results/history.
- One current two-page UI snapshot releases on close/retirement; no UI record is
  saved. A DATA-object/ticket-scoped configuration cache avoids copying the
  display-name map on every point query. Native restore rebinds current providers;
  actual save/load then H is included in the focused course.
- Package/loose DATA and text overrides, typed catalog templates and a trusted
  package-attested full-view factory are exposed. Invalid profile/view selections
  fail pre-menu publication. Runtime factory failure offers explicit built-in
  fallback/Cancel; configuration precedence and owner facts are preserved.

## Focused verification

`main_project/tools/verify_ph_status.ps1` runs direct real Explore PH entry in
isolated storage, seed/input controls and compact output roots. Each run pins
HEAD, engine/native/classic/runtime/test hashes, verifies returned stage/result,
source freshness and process exit, and rejects script errors. Only the known
root-certificate-store environment diagnostic is excluded. No copied project,
export, full project suite or historical-artifact sweep is used.

The preview course exercises real H entry, first/second layering, outside clicks,
repeat rejection, read-only clock/pools/practice, default/remapped/wheel bindings,
independent holds, lifecycle-confirmation precedence, current-scope hooks and
stale/malformed/removal/retirement cases, scale bounds, long text/wheel scrolling,
repeated-chain release and the existing exact-vitals pause control. Controlled
future LAW/MAGIC services are explicitly probes; the main composition/projections,
navigation, input and native operations are real production paths.

| Focused course | Result and root under `main_project/tests/.runs/` |
| --- | --- |
| rendered preview | **63 pass**; `ph-status-rendered-bab32890c2be437ea61480217f7d68b3` |
| independent headless logic, including actual save/load | **75 pass**; `ph-status-headless-99a092a374104eb6a5e586ee61d5a4b8` |
| installed package/captured loose override and replacement view | **31 pass**; `ph-status-rendered-9b118cb8599c428e8bc9223dd407a3b3` |
| runtime factory failure and explicit built-in fallback | **33 pass**; `ph-status-rendered-b6833cbb404a4c8791102874c697c97d` |
| malformed profile rejection and corrected atomic publication | **4 pass**; `ph-status-headless-8dd9d05ff31e4ab49c0f856a39de21aa` |

Reviewed captures in the rendered preview root: `status-summary.png`,
`status-health.png` (real stock missing-condition behavior) and
`status-controlled-healthy.png` (explicit controlled LAW/MAGIC hook result).
The latter demonstrates the future interface, not a shipped healthy/legal owner.
Mod capture `status-summary.png` shows the real captured loose display override.

Final runtime scripts/content match the reviewed63-assertion rendered snapshot;
only test factory fault timing and launcher art-hash inventory changed afterward.
The final invalid course pins the actual SPOP.RCI parchment, ART_PAL.COL palette
and FONT0003.FNT font. Earlier launcher inventories also included unrelated rest
art hashes; this metadata correction changes no rendered source or behavior.
Scoped freshness comparison is in `ph-status-dev/freshness.json`. Earlier
successful mod evidence is reused only for the unchanged contribution/precedence/
replacement behavior; later guarded reads and lifecycle/input paths have the
final headless/rendered evidence above. No failed or stale run is substituted.

`git diff --check` passes and new contract/evidence links resolve. Broad HUD tests
were not run; their updated call sites are maintained for later qualification.

Scoped full-composition cost observation with38 actual residents:100 Status reads
took59,490 microseconds total in the final rendered preview, content ticket1;
preparation15,677,894 microseconds in that run. No competing demanding job ran.
This measures this actual composition, not a global budget/stress sweep.
WORLD identity reads do not copy its visit/geometry graph; unchanged validated
configuration is reused within the checked DATA object/ticket scope.

Initial/failed runs remain evidence. Screenshot review found and fixed a cached
canvas transform on reopening. An oversized controlled message was correctly
rejected by the1000-character contract; the scrolling fixture now uses a valid
805-character player-facing message. A real rendered overflow check then drove
explicit local modal wheel routing; its final range126/page92 scrolls23 native
units without closing. The factory-failure fixture initially failed during a
second valid pre-menu probe; failure is now injected only after actual entry to
test runtime recovery. No failed result is counted as passing.

Reproduce a focused interactive preview (omit `-Interactive` for automation):

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_status.ps1' -Mode rendered -Stage preview -Interactive
```

Other focused stages are `logic` (including real settled save/load), `mod`,
`invalid`, and `factory`. Physical-controller/IME and human visual acceptance,
the broader HUD course (its H/details expectations are maintained), broad rest/
startup/SAVE/regression matrices and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization** where
comprehensive execution is required. No unavailable or deferred check passes by
implication; missing real owner integrations retain their own gates.

Changed production surface: Status DATA/profile/text, read-only composer, stock
view/factory registry, current WORLD identity read, and session/startup routing/
binding/disposal. Maintained tests are `ph_status_cases.gd` plus the adjusted
`ph_hud_cases.gd` callers. Documentation updates centralize the H mapping,
interfaces, execution and cleanup without changing prior acceptance history.

Compacted **15 exact owned inactive roots** after all launchers returned and an
ordinary non-elevated engine/decoder inventory was empty. Removed168 disposable
files /9,855,794 logical bytes after verifying108 archived unique-input members
and133 retained evidence hashes. Reports, original failures, fixture/source
identities and captures remain:163 files /6,097,185 logical bytes in those roots,
excluding the small shared ledger. Allocated storage was not measured. No copied
project/full build/export was created. Exact containment/no-reparse checks,
pre-deletion manifests and verified ZIPs guarded isolated user/roaming/local tree
removal. Earlier/unrelated roots, shared caches, real player settings/saves and
external/reference/base data were excluded. Audit records are under
`main_project/tests/.runs/ph-status-dev/{owned-roots,cleanup-verification,freshness}.json`
and each root's `status-compaction.json`; `changed-files.txt` records the review
surface. Cleanup closes no qualification or acceptance gate.

Finished **11:11:12 EST (UTC−05:00)**; elapsed **35.2 minutes**. Bounded Status implementation and focused verification are complete; human review and listed future/comprehensive gates remain open.

## Silent Status follow-up — December8

User requested silent Status popups to match DFU. Removed the shared dialog-click
dispatch from stock `StatusView.proceed()`. Opening, advancing and closing now
request no UI click sound; shared audio and other windows are unchanged.
Focused rendered `preview` passed63 assertions, including real outside clicks,
keyboard/remapped input, two-page progression and closure. Inspected the current
health-popup capture; presentation remains unchanged. Sound-dispatch absence was
verified from the Status entry/handler paths, not through an acoustic recording.
`git diff --check` passed. Run:
`main_project/tests/.runs/ph-status-rendered-e13297855ed4444bb43c7ef518f4fb56`.
After launcher completion and an empty ordinary engine/decoder inventory,
compacted this exact root:12 disposable files /831,060 bytes,6 archived unique
inputs and10 retained evidence hashes. Records are under
`main_project/tests/.runs/ph-status-silent-dev/`; reports and captures remain.
Broader checks and exports remain deferred pending explicit authorization.

Focused interactive preview:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_status.ps1' -Mode rendered -Stage preview -Interactive
```
