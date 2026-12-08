# Status and Rest mod-support review — December8, 2026

User requested `review-mod-support` for Status and Rest and explicitly authorized
repairs. Started **11:35:19 EST (UTC−05:00)** from clean HEAD
`aa393f7c550c46b038b9ecb4117314078393047f`; estimate30–50 minutes. Changes remain
uncommitted. This is a focused extension-boundary review, not parent feature,
milestone, export or comprehensive qualification.

## Findings and repairs

| Finding | Evidence and consequence | Correction |
| --- | --- | --- |
| P1, future Rest collaborator freshness | A controlled ready MAGIC guard expired inside `rest_query`, yet the real Rest query returned allowed. Reentrant registration replacement also succeeded. No shipped real MAGIC guard is claimed. | Check `rest_current` before/after callbacks, reject reentrant binding and compare scalar registration epochs. Retirement fails the current guard pass even for optional allow fallback. Existing owner roles and recovery mechanics remain authoritative. |
| P2, Rest replacement artwork geometry | Real installed308×82 PNG moved the timed hit region from logical87,63 to10,63. Render inspection also exposed texture minimum-size expansion. | Resolve full-resolution media through the ordinary adapter, render into the fixed154×41 logical selection frame and scale sampled button backing consistently. Set texture expansion policy before assigning texture/size. |
| P2, exposed Rest hours label unused | Installed `labels.hours` changed only a tooltip; the visible question remained hardcoded. Long questions could overlap the numeric field. | Compose the visible default question from the resolved hours label, retain full `prompt.*` catalog replacement, and put long wrapped/scrollable questions above a bounded numeric row. Stock wording remains `Rest/Loiter how many hours :`. |
| P2, Rest text precedence | Editing the reasons field for an unrelated threat message masked an explicit installed `result.timed` catalog replacement. | Explicit mode-specific result text precedes policy/reason fallback for completed/stopped outcomes. Actual failure reasons still use their reason identity. |
| P2, Status template validation | `{health}` was accepted inside the time template although the clock consumer never supplies it, producing missing text after publication. | Validate placeholders per template before publication. Unsupported substitutions fail atomically; corrected content recovers normally. |
| P2, trusted replacement view contracts | Rest checked only generic OBJECT argument types, unlike Status. Both could accept a detached node already queued for deletion, including one deleting itself during capabilities. | Validate Rest object argument classes and monitor capabilities errors. Both registries reject dying/attached instances before and after capabilities. Preserve the existing trusted package-attested API and runtime recovery. |
| P2, bounded Status projections | Valid section results were deeply copied with arbitrary extra owner fields. | Copy only declared bounded consumer fields; detach the small conditions message list. No owner graph or read history is retained. |

## Extension scope and trace

The maintained `popup_mod_review_cases.gd` fixture installs an actual
`popup.fixture` package with declared rest/status/media/text capabilities in an
isolated mod root. Normal discovery, DATA validation, deterministic package/loose
precedence and atomic publication precede ordinary Explore Privateer's Hold.
Factories are staged with actual package/version attestation before menu entry.
No executable mod paths or new language/runtime are introduced.

| Intended extension | Consumer checked |
| --- | --- |
| Rest `time.rest:policies/dungeon`, complete supported modes/limits/segment/pacing, reasons/labels/shortcuts/view | Package timed limit5 is superseded by loose limit2. Real owner rejects3 hours, accepts1, uses modified300000ms segments and advances the actual TIME calendar. Independent simulation hold still prevents advancement. Renamed Dream action opens with mod shortcutB; stable mode identity remains timed. |
| Rest `rest` catalog | Real installed result override `Moonrise.` reaches the settled outcome despite unrelated policy reason edits. Resolved hours label reaches the visible native numeric prompt. |
| Rest image targets | Installed PNG export plus loose `rest.selection` target resolve through real media discovery/decoding and the stock view. Corrupt PNG fails publication; replacing the same input with valid PNG recovers. Baseline remaining/past art stays on the existing external classic source. |
| Status `ui.status:profiles/default` | Package location Package Hold is superseded by loose Loose Hold under the same WORLD stable ID. A clock template using year reads the real calendar. Unsupported per-template substitutions reject before a DATA ticket exists. |
| Whole-view replacement | Both actual package-attested factories reach the normal session entry. Isolated negative registry probes cover wrong argument class and dying nodes; these probes do not claim package discovery or script sandbox coverage. |
| Future owner hooks | Controlled MAGIC Rest guard and LAW Status section exercise checked callbacks and bounded detached outputs. They establish interface behavior, not delivered disease/poison, legal standing, checkpoint/effect or regional gameplay. |

Source inspection covers unchanged fixed semantic target identities, supported
schema/ranges, existing catalog placeholder signatures, content-ticket scoped
queries/caches, required owner routing, media type/reference validation and
current settled SAVE boundaries. This review adds no cumulative receipts, saved
UI state or active Rest restore support. Rest epoch is one current-binding scalar;
registrations release on removal/rebind/retirement. Status projection exists only
for the current read/opening and releases with its current view. Existing state
purposes and consumers remain in the linked contracts.

## Focused verification

Engine Godot4.7.2 official `ed1daf0bf`, Windows D3D12/Forward+ for rendered
checks, real current adapter composition and classic PH content. Each launcher
uses disposable APPDATA/LOCALAPPDATA/user roots, records engine/source/native and
classic-input hashes and checks freshness after completion. No user mods/settings,
reference/base data, commits or exports are changed.

| Independent command | Result | Exact run directory under `main_project/tests/.runs/` |
| --- | --- | --- |
| New installed-mod fixture, headless valid |36 assertions pass | `popup-mod-review-headless-473fa5afa0d14fa78830f72bfdfc4579` |
| New installed-mod fixture, rendered valid |38 assertions pass, including two frame-availability checks | `popup-mod-review-rendered-a49b452284bb47c984530b2d80b94d5f` |
| Invalid Status substitution, corrected candidate |5 assertions pass | `popup-mod-review-headless-eff16cd333db4370bb76043d0c40f318` |
| Invalid PNG, corrected candidate |5 assertions pass | `popup-mod-review-headless-6d76db2161a24f9a9412ba1b74798371` |
| Existing stock Status preview, headless |60 assertions pass: actual facts, two-stage input, remap, scoped future sections/unknown fallback, focus/scrolling/retirement | `ph-status-headless-897711c4e606461ab11cff08de359f12` |
| Existing stock Rest polish, rendered |57 assertions pass: real typing/submit, mode outcomes, focus, dismissal, overflow and final stock wording | `ph-rest-rendered-37c895a95caf430291c9146ee7a5a509` |

These are201 assertions across six focused commands; they are not a comprehensive
matrix. Inspected final installed-mod normal/long-question captures and the final
stock Rest prompt. Replacement art stays inside its logical frame, native input
remains readable and the stock prompt retains its full wording. `git diff --check`
passes. Final freshness audit compares all471 hashed runtime script/content inputs
from the final rendered installed-mod run against the current tree: zero changes.
The final added stock-question assertion changes only the test fixture; production
identity remains coherent. Invalid-candidate runs precede the additional dying-view
probes; their DATA/media inputs and rejection paths were unchanged thereafter.

Baseline reproduction `popup-mod-review-rendered-ca902145ccc548439481b319a46bd656`
records the actual failing media position, visible-label, result-text, stale guard
and reentrant-binding checks. Initial root `...2edef2afc4f54bd19742a4ab78a44def`
failed because a fixture-owned simulation hold prevented starting the activity;
its aborted fixture/result is not passing evidence. Root
`...ff6769c78ee844b481b9fce4fc485455` isolated the remaining fixture mistake of
advancing only50ms against75ms pacing. The fixture now advances two bounded50ms
steps and observes a real300000ms commit. Root
`...805abb276fdf4a049d9d4162d10c649f` passed its then-current32 assertions but visual
inspection found texture minimum-size expansion; final38/36 assertions include
the added image/backing bounds and post-capabilities deletion probes. Original
failures/captures remain. Only the known Windows root-certificate-store diagnostic
is excluded by the launchers; script errors and other engine errors fail checks.

Reproduce the focused installed-mod path:

```powershell
& ./main_project/tools/verify_popup_mod_support.ps1 -Mode headless
& ./main_project/tools/verify_popup_mod_support.ps1 -Mode rendered
& ./main_project/tools/verify_popup_mod_support.ps1 -Mode headless -Stage invalid-status
& ./main_project/tools/verify_popup_mod_support.ps1 -Mode headless -Stage invalid-media
```

## Limits and deferred gates

Supported customization remains the published bounded profiles, catalogs, media
targets and trusted factory contracts. This does not add new arbitrary rest modes,
untrusted executable UI scripts, arbitrary callback owners, fabricated regions or
legal/medical facts. Original and reference data remain read-only. No new library,
third-party code or proprietary bitmap is introduced; blue PNG review artwork is
generated as a disposable test input. Existing art/font/audio provenance remains
unchanged. The hours-label wording is an explicit baseline presentation correction.

Real future LAW/MAGIC/QUEST/ECON integrations, active scheduler SAVE, human visual
acceptance, physical-controller/IME qualification and named parent feature gates
remain open where applicable. Broader startup/HUD/Rest/SAVE regression matrices,
performance/platform sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**. This review neither runs
nor waives them, and changes no milestone/readiness acceptance status.

## Evidence retention and changed surface

After every owned launcher returned, ordinary non-elevated process inventory
confirmed no Godot/decoder activity. Compacted13 exact owned inactive roots using
containment/no-reparse checks, source manifests and verified ZIP archives. Removed
208 disposable files /5,937,323 logical bytes after verifying166 archived unique
input members and117 retained evidence hashes. Retained143 files /1,338,467 logical
bytes in those roots, excluding the small shared review ledger. Allocated storage
was not measured. No copied project/full build/export was created. Earlier or
unrelated runs, real player storage and external/reference/base inputs were excluded.
Records: `main_project/tests/.runs/popup-mod-review-dev/{owned-roots,cleanup-verification,freshness}.json`
and each owned root's `popup-compaction.json`.

Production changes are limited to Rest view/registries/participant checking,
Status profile validation/composer/registry, and the Rest hours-label baseline.
Maintained verification adds `popup_mod_review_cases.gd`, its launcher and startup
fixture selector, plus one stock Rest wording assertion. The two current feature
contracts document corrected behavior; this record and the cleanup ledger carry
execution evidence. No new gameplay values, SAVE schema, native adapter or library
is introduced.

Finished **11:58:08 EST (UTC−05:00)**; elapsed **22.8 minutes**. The bounded review,
authorized repairs and focused verification are complete. Listed future-owner,
human acceptance and comprehensive/export gates remain open.
