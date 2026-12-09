# Magic/spell mod support — review and authorized repairs

User assignment: review the magic/spell systems delivered in this chat and repair
issues found. Start **December 9, 2026, 10:02:58 AM EST (UTC−05:00)**, clean HEAD
`676f2aaf10db5356f8ee06f426c63be50979b6a6`. Godot 4.7.2 `ed1daf0bf`, Windows.
The repository `review-mod-support` skill governs this focused review. All changes
remain uncommitted for the user. This requests no comprehensive checkpoint,
corpus sweep, Windows export, new effect family or autonomous enemy AI.
End: **December 9, 2026, 10:39:53 AM EST (UTC−05:00)**. Review, six authorized repairs, targeted
verification, documentation and exact owned-run cleanup are complete.

## Findings and repairs

| Finding | Before / consequence | Repair and evidence |
| --- | --- | --- |
| Native/classic spell ID collision — high | A native spell and structural classic source could share an ID. `spell` chose native while `summary` was overwritten by classic conversion, invalidating learned browsing or reporting a different spell. The installed reproduction's collision candidate was incorrectly accepted. | MAGIC rejects the shared lookup identity collision before publication. Its current index stays empty on rejection. Use a distinct native ID or edit the actual source in its own domain. [Definitions](../../../main_project/scripts/magic/definitions.gd), `._build` and `validate_candidate_spell`. |
| Supported classic starter grants rejected — medium | PH `magic.grants` checked only native `magic.definitions` rows, although the learned owner accepts complete converted source IDs. A supported classic grant was rejected by the installed reproduction. | Scenario reference validation delegates to MAGIC's exact current candidate index. Supported native/classic grants validate together; an unknown second active classic component rejects the complete required grant before menu entry, with the source ID/reason. [Scenario adapter](../../../main_project/scripts/data/m2_scenarios.gd), [composition](../../../main_project/scripts/startup/startup_shell.gd). |
| Stock Details geometry and long text — medium | The valid profile's70px Details panel expanded to98px because its child minimum width was hardcoded. Initial width repair then exposed clipped long descriptions: fixed child heights kept wrapped lines outside the scroll area. Visual inspection caught this coverage gap after the width assertion passed. | Content has no forced stock width and refits height from its resolved wrapped layout, including scrollbar width changes. Maintained checks require70px viewport, every wrapped line in its label and actual vertical scrolling. Captures inspect the start/end of the description. Custom captions/sorts and exact entry identity after reorder are retained. [Stock view](../../../main_project/scripts/ui/spellbook_view.gd), `detail_label` / `fit_detail_label` / `details`. |
| Replacement-hand diagnostics attributed classic art — low | The real texture came from a package export but diagnostics always retained classic texture provenance and an unconditional controlled-payload flag. Code inspection established this mismatch. | Diagnostics retain selected texture provenance and separate classic logical-geometry provenance; the unrelated payload claim is removed. Maintained rendered assertions check the real640px texture and `magic.review` winner. [Casting hands](../../../main_project/scripts/av/casting_hands.gd). |
| Reserved stock whole-view ID could be staged — low | Staging accepted a factory under `stock.spellbook-v1`, while `create` always selected the built-in for that ID. A mod could receive staging success for a callback that would never be used. Code inspection established the silent shadowing. | Staging rejects the reserved provider explicitly. A distinct package-attested factory remains supported and is exercised through the real selector. [View registry](../../../main_project/scripts/ui/spellbook_views.gd). |
| Stale readiness hint — low | The stock profile still said readiness was unavailable and exposed an implementation-task ID, even while a modded spell had a real quote and successfully cast. The rendered capture exposed this contradiction. | The DATA caption now instructs the player to choose Ready. Actual rejection/restriction reasons continue to come from the owner; no false success is inferred from the hint. [Stock profile](../../../main_project/content/ui/spellbook.json). |

The first installed reproduction is
[this failed-before report](../../../main_project/tests/.runs/magic-mod-support-headless-31c20b5690fe47b7b641a72bb2ffb629/repro-result.json).
It also demonstrates that the original package/loose magnitude override already
reached real CHAR healing:17 points at cost7. That working path was preserved.
The other two initial failures were fixture defects: a new helper shadowed an
inherited `source` signature, and the reused native helper assumed200ms rather
than the modded70ms wind-up. The owned parse-failed process was stopped normally;
the helper is now named explicitly and native timing is a parameter. No gameplay
assertion was weakened or production rule changed to accommodate a fixture.

The existing selector's converted-healing assertion was also stale after real
health providers shipped: it still expected provider unavailability. It now
requires actual first-party availability/semantic support while preserving the
separate definition-versus-casting boundary. External effect-provider diagnostics
now name their actual unqualified scope rather than claiming all real families
are absent.

## Definition-to-consumer trace

| Extension point | Reviewed path and practical limit |
| --- | --- |
| Effect/native/classic identities | Package discovery/capabilities → DATA add/replace/patch → complete mappings/variants/index validation → MAGIC point queries → learned/captured stable entry. Labels/order never select another ID. Native and source lookup IDs are now unique. |
| Costs, timing and delivery | `magic.casting` models/default policy → current own-actor quote/admission → payment/release/recovery and actual flight. Configured floor7,70/30ms timing and NPC template+spell free policy reach production consumers. Fixed cost applies only to non-scaling models. |
| Immediate effect models and defenses | `magic.health` cross-checks provider/action/school/components → cached policy/model → ordered chance/save/magnitude → typed CHAR intake and required NPC result delivery. New data aliases use actual compiled health executors. Unsupported families/providers remain unavailable. |
| PH grants and access item | Authored native/converted source grants → current semantic candidate validation → actual fresh MAGIC initializer; kit supply → ITEM construction/custody/access/native restore. Neither catalog presence nor a label fabricates possession. |
| Profile, text and stock selector | Targeted profile geometry/captions/sorts and text catalog → the registered stock-compatible view → exact owner Ready/forget/order requests. Narrow layouts no longer inherit98px content width. |
| Spellbook and hand media | Media exports/targets and captured loose precedence → actual atlas/audio/hand consumers. Source atlas layouts and six-record hand geometry remain bounded contracts; arbitrary new atlas cells/frame sequencing are not promised. |
| Whole-view and script trust | Distinct package-attested pre-startup `spellbook-view-v2` factory, typed fresh-instance/capability checks and stock-or-cancel recovery. This does not load arbitrary script paths or qualify general restricted/trusted effect-provider execution. |
| Publication, useful lifetime and native SAVE | Shipped → resolved packages → captured loose inputs; invalid candidates publish no MAGIC index, menu locks content, reference tickets/staging end at finish. Current learned/pool/book/flight facts restore without admission or payment replay. Required compatibility still rejects changed definitions/rules. |

The new scenario check performs a narrow conversion against MAGIC's **one current
candidate index**, with the exact DATA ticket. It copies/scans no catalog per
grant. DATA's sorted reference phase validates `magic.definitions` before
`session.scenarios`; unavailable/outdated staging fails explicitly. Finish releases
the candidate ticket and index staging. Runtime queries remain behind normal
publication gates. No journal, receipt history, new trust grant, library or native
format change is introduced.

Authoring details and intentional limits are documented in the new
[magic content guide](../../../main_project/content/magic/README.md), including
top-level patch semantics, matching model records, source IDs, units, trust and
strict save fingerprints. UI/art replacements use their own presentation paths;
some cosmetic definition edits still invalidate saved knowledge under its strict
fingerprint. No migration or unrestricted compatibility is promised.

## Focused verification and freshness

The maintained [fixture](../../../main_project/tests/magic_mod_support_cases.gd)
uses an installed data/media package and a captured loose override under disposable
storage, with all ordinary adapters/current classic data. Explicit wound setup,
the UI factory and NPC grants/decisions are controlled. Casting, effects, CHAR,
actual geometry, ITEM book access and native coordination are production owners.
It does not replace a runtime effect receiver or claim autonomous AI.

| Command / focused scope | Final result |
| --- | --- |
| `verify_magic_mod_support.ps1 -Mode headless -Stage native` | **81 writer +24 fresh-process reader assertions passed**; [writer](../../../main_project/tests/.runs/magic-mod-support-headless-1ebece7d88874767a455e919eb1487d2/native-result.json), [reader](../../../main_project/tests/.runs/magic-mod-support-headless-1ebece7d88874767a455e919eb1487d2/native-reader-result.json) |
| `verify_magic_mod_support.ps1 -Mode rendered -Stage review` | **59 assertions passed**, including actual mod texture/provenance, complete wrapped lines and scroll extent; [report](../../../main_project/tests/.runs/magic-mod-support-rendered-f0eb0eafb1374d4a90f53b509202eeed/review-result.json) |
| `verify_magic_selection.ps1 -Mode headless -Stage mod` | **138 assertions passed**, including directly affected selector registration/fallback, media/text/loose precedence, stable identity, input, complete conversion and no cast authority from inspection; [report](../../../main_project/tests/.runs/magic-selection-headless-37eae3740e9745778ebff09ef972d25a/mod-result.json) |

These commands use simulated controls and isolated APPDATA/LOCALAPPDATA. The
package changes both supported spell content and real behavior: chance100,
17-point healing from the captured loose override, cost7,70ms wind-up /30ms
recovery, and an explicit real rat's template+spell free-payment policy. A converted
classic source applies its complete9-point healing. Sorting/reorder preserve
captured learned identity. The data-only source with a valid first component and
unknown second component cannot become a partially usable required spell.

The native writer/reader preserve the actual modded learned entries/current pools,
book custody and released flight. Restore has no synthetic effects/admission RNG,
payment or practice; missing required rules and old-scope tickets reject. Current
MAGIC candidate reference queries are unavailable after finish. No live adoption
of edited loose bytes occurs. The custom view is a first-party fixture factory
returning the stock-compatible view under a distinct package-attested ID; this
qualifies that registration/consumer seam, not arbitrary executable mod loading.

Rendered captures were visually reviewed: [custom profile and start of description](../../../main_project/tests/.runs/magic-mod-support-rendered-f0eb0eafb1374d4a90f53b509202eeed/modded-spellbook.png),
[complete settings at the scroll end](../../../main_project/tests/.runs/magic-mod-support-rendered-f0eb0eafb1374d4a90f53b509202eeed/modded-details-end.png),
and [opaque purple qualification hand texture](../../../main_project/tests/.runs/magic-mod-support-rendered-f0eb0eafb1374d4a90f53b509202eeed/modded-hands.png).
The purple image is intentional test art, not a new game asset or visual-polish
claim. Details viewport is70×104 logical pixels, with62×169 scroll content after
its8px scrollbar. The corrected readiness hint and final magnitude/chance fields
are visible. Physical controller/audio-device and human acceptance remain separate.

The complete current adapter/data composition measured **1,000 spell point reads
in27,517µs**, with the existing two successful candidate builds unchanged by those
reads. The rendered observation was31,513µs. Final candidate preparation was
12,572,807µs; MAGIC reference copy/validation10,889/879µs and scenario reference
copy/validation133,087/3,320µs. These are measured observations, not invented budgets
or broad scaling/performance qualification. The narrow reference check reuses the
candidate index rather than reconstructing graphs or copying catalogs per grant.

`magic-mod-support-dev/source-freshness.json` verifies all **517 inputs** for each
final mod-support command and514 for the selector, plus14/9 selected classic
hashes, against the final worktree. Engine/native library hashes, fixture identity
and original failed reports are retained per run. The final commands use the same
runtime/content/helper inputs; no stale result is counted for the later wrapped
layout/hint fixes. Root-certificate-store noise is the sole excluded benign engine
warning; the passing runs contain no script/resource errors. The new automated
launcher no longer exposes an unsupported interactive switch; PowerShell parser
validation passed.

The casting, immediate-health executor/math, CHAR defense/intake and ITEM book
construction implementations/data were not edited by this review. Their prior
[health/death/retry evidence](MAGIC-HEALTH-2026-12-09.md) is reused only for those
unchanged owner semantics, alongside the fresh real alias/NPC/restore checks
above. No full catalog, timed-family, defensive-lifecycle or autonomous-AI pass is
inferred from the representative override.

## Remaining obligations

| Gate | Status |
| --- | --- |
| Named mod review / authorized repairs | Six issues repaired; focused checks passed in the stated scope. No unresolved defect remains among the reviewed promised extension points. |
| Human/physical-device review and user acceptance | Pending; simulated input is not human acceptance |
| Arbitrary executable effect providers, timed/defensive families, autonomous NPC casting | Not delivered by this bounded feature/review |
| Full classic-source-catalog qualification | Deferred, awaiting explicit user instruction and authorization |
| Comprehensive feature/project regression/stress/platform checkpoint and all Windows exports | Deferred, awaiting explicit user instruction and authorization |
| Parent IMP-033/034/058, PH-12/27 and M3 | Open; no status promoted by this review |

## Cleanup and delivery

Compacted **10 exact owned inactive roots** after all launchers returned and
ordinary engine/decoder inventory was empty. Removed185 disposable files /
2,908,986 logical bytes after verifying173 archived unique-input members and91
retained evidence hashes. Independent post-cleanup checks verified archives,
protected evidence and absent payloads. Retained100 files /1,348,663 logical bytes
in those roots, excluding the small shared audit; allocated storage is unmeasured.
Original failures, source/fixture identities, native/mod/settings recovery inputs,
compact logs/reports and reviewed captures remain. No full build/export was
created or retained; no unrelated run, player storage, installed library or
external/reference/base data was removed.

Exact manifests, containment/no-reparse deletion plans, results, independent
`cleanup-verification.json` / `selection-cleanup-verification.json` and final
`source-freshness.json` are in `main_project/tests/.runs/magic-mod-support-dev/`.
The metadata-only retention sample is23,330,411,738 logical bytes /173,793 files,
with no reparse traversal; its eight largest older consumers remain protected in
`retention.json`. This was no historical content audit or broad verification.

Changes are confined to the six repaired boundaries, their maintained fixtures /
launcher, mod authoring guide and current task/contracts/evidence. No gameplay
formula, new effect capability, native format, external data, library or toolchain
was changed. User acceptance and the remaining gates above stay open. Final local
link checks passed for37 review/guide/affected-contract targets, and final
`git diff --check` passed. Completion time is recorded above.
