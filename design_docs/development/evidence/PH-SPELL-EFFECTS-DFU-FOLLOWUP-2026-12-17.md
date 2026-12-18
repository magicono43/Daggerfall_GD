# PH spell effects follow-up · December 17, 2026 EST

[Source audit](PH-SPELL-EFFECTS-DFU-CONSISTENCY-AUDIT-2026-12-17.md) · [Mod authoring](../../../main_project/content/magic/README.md) · [Previous coverage](PH-SEVEN-SPELL-EFFECTS-2026-12-17.md)

The user authorized the recommended repairs in audit priority order, with Lock and Open excluded. The changes use the existing Godot book, HUD and choice controls. No spell grants, prices, attack rules, creature eligibility, travel destinations, classic mappings, media, charge timing or save fields changed. All dedicated door records and both prepared descriptions compare equal to the starting catalog. Shared widgets still serve the whole book.

## Player-visible changes

| Audit | Change and limits |
| --- | --- |
| SC-01 | A new disclosed Soul Trap mark says “Trap active.” The HUD reports the player's result when the claim resolves. A successful roll without a usable empty trap explains why the target survived at 1 HP. A compatible extension, skipped claim or unfinished insertion cannot announce another capture. A profile allowing death without a container gets a different line. |
| SC-02 and 03 | Initial Ready and Recast share a manual fire prompt. Automatic handoff is quiet. Refused selections retain the underlying reason and show short localized text. Fire Dart has four working hover targets. Target and element are inert, with a keyboard focus hint. |
| SC-04 and 06 | The current delivery distinguishes interception, a real save roll, immunity, a failed chance roll and a routed reflection. A partial save alone never gives a total-failure line. Feedback covers the player's own defense or return and disclosed direct contacts. No area target list, concealed target name or hidden diagnosis. The HUD keeps distinct results separate. |
| SC-05 | When a warning is due, MAGIC compares active effects by expiration time. Detect Treasure cannot hide an expiring Detect Enemy. A depleted Shield, a suppressed effect or a different resource pool cannot hide a loss either. Strength, counter schools and self eligibility, True vs Normal break rules, additive ward caps, travel speed and simultaneous expiry matter. Independent shields, pulses and stat bonuses remain individually useful. Details distinguish expiry from weakening. Edited book icons follow disclosed self effects. Default older markers, the nonblinking warning, +N and the full Vitals and effects list remain. |
| SC-07 | The HUD shows whether a paid Dispel succeeded. Cancel stays quiet. Recall clarifies local travel. Identify reports live price, funds, limit and the number identified with singular and plural forms. Create Item confirms the offered label and remaining game time after insertion. Existing picker layout and choices remain. |
| SC-08, 10 and 11 | On entry the first row is captured for inspection. The list clips after 16 full stock rows. Classic captions have a second line where needed. The learned name is separate from the effect title. Shipped English retains N/A, actual zeroes and divisors in the settings and uses shorter singulars, ranges and quoted lines in prose. Long entries remain scrollable by pointer, keyboard and D-pad. |
| SC-09 and 12–15 | Selective starts cover player concealment, Slow Fall, active paralysis and silence, Health regeneration and actual attribute drain. A new Health regeneration source can start at full Health. Symptoms use the existing authorized symptom boundary. The book distinguishes encounter score, cast chance and interception, qualifying hits, valid social targets, detector colors and limits, swimming, breath, jumping, damage, falls, healing, transfers and disease eligibility. No new diagnosis, dormant trigger, generic heal notice, ending toast or inferred hit from AV. |

## Mod support review

**Compatibility finding.** A mod that formerly added a missing English key now supplied by the game must change that row from `add` to `replace` and preserve its declared signature. The catalog rejects a duplicate add. Existing keys keep their original base, classification and signatures. The English wording changed on 61 existing keys. Added locales and unique mod IDs still use `add`. The [example in the guide](../../../main_project/content/magic/README.md) shows ordered substitutions. A gameplay mod changing a detector color, trigger, pool units, eligibility or cap also needs to update prose that describes that rule. These are authored strings.

- Followed `text-catalog-v1` through DATA publication, locale lookup, single-pass literal substitution and actual book, picker and HUD consumers. Checked a replacement frame and narrower layout, long scrolling text, a renamed effect, a price with reordered placeholders, missing locale fallback, a package locale plus a loose English override, and a package outcome line. A malformed required signature failed in isolated catalog intake. Live pricing stayed intact. No new text parser or script permission.
- Checked stable spell/variant identities, the existing manual order and current book icon lookup. A replaced effect can supply its literal label instead of the shipped English heading. A separately authored title or caption wins. Unknown effect headings recover without an internal ID. Optional missing art keeps its existing fallback. The modded HUD route still owns filtering, backlog, timing scale and repeat template.
- Unchanged base identities cover 130 definitions. All 128 in scope have quoted bodies, including 70 new ones. Of these new bodies, 65 have recipes, one is the recipe-less Magicka transfer and four are contact adapters. Contact descriptions do not grant casts. All interpolated stock magnitude/chance fields have a matching component. Text only, zero new effects, variants or spells.
- Player choices, timed sources, diagnoses, learned icons, stored souls and other gameplay facts retain their existing owners and SAVE limits. A personal icon uses a current knowledge-revision index, invalidated on book changes or retirement. Per-entry feedback is consumed on committed delivery. Soul feedback lives only in unfinished lethal work until CHAR releases it. Only undelivered HUD work uses the bounded session queue. No stored popups, additional roll, input replay, permanent receipt or migration.

## Focused verification

Windows Godot 4.7.2 stable ed1daf0bf, Intel UHD 630 D3D12 Forward+ for rendered runs. Baseline Git `d95edb270bba766076d58de0fb62519e66f87c69` plus the changes identified in each local source manifest. The controlled PH runs use the ordinary entry, DATA opening clock and fixed zero seed with disposable providers for setup, isolated casts and faults. Each selected stage ran separately. Output identities, classic input hashes where supplied, process results, relevant screens and fixture inputs are in the exact roots below.

- The [audit](PH-SPELL-EFFECTS-DFU-CONSISTENCY-AUDIT-2026-12-17.md) records the DFU 1.1.1 source, localized tokens, FONT0003 advances, 259 × 164 frame, 10-unit parchment inset and 22-unit rounding. Compared stock PH renders at 1280 × 800 and 1152 × 648 with those measurements. Sixteen rows are visible without a partial next line. Fire Dart shows the intended target, element, editable icon and effect. The compact Lesser Healing body gives nine lines at 198 × 88 versus the earlier GD 286 × 110 and the inferred DFU ten lines at 220 × 110. Its N/A fields remain honest. The alternate shadow, effect subgroup spacing and the 0/25 refusal are visible. The stock picker chrome, system hover bubble and optional scroll path retain Godot controls.
- Before and after timing came from the same bounded seven-book sampler on the stock 45-entry book. Median of seven headless row rebuilds was 18.19 → 19.98 ms, including the newly inspected first row. Formatting the entire book offline was 21.16 → 24.80 ms per batch. That extra 3.64 ms covers all 45 entries with titles and filled bodies. Selecting a row requests only the headings. Opening an effect formats its body. No extra definition-index builds. One hundred six-group reads took 74.50 → 69.70 ms. These short local samples include run variance. No general speedup is inferred.
- Warning work is bounded by active records and eligible counters. The sorted cohort calculation runs at most once per requested projection with a warning candidate. It adds no per-frame record scan or timer. The HUD measures a maximum of four lines per routine row. Stable rows no longer get reset to height 1 and back to measured height on every scroll update. The no-gem render went from an ellipsis hiding the outcome to two fully visible lines inside 783 × 48 pixels. The maintained check compares drawn label count, visible count and clip bounds after draw.
- The launch guard found exactly one count change, `text.catalogs:spellbook` from 122 to 354. The 232 additions consist of 70 descriptions, 61 captions, 41 titles and 60 feedback, picker and control strings. Reviewed those keys and adjusted the per-path inventory. Base signature checks and a read-only CSV/definition join found no missing in-scope body or missing referenced numeric field.


### Local run record

Each directory is relative to `main_project/tests/.runs/`. The prefix identifies the script family and mode for `& ./main_project/tools/verify_magic_<family>.ps1 -Mode <mode> -Stage <stage>`. The launch rows use `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`. The corpse reader runs as the second process of the defense check.

| Directory | Stage | Observation |
| --- | --- | --- |
| `magic-utility-headless-faf20b46f5f9476db432fe81f2658379` | seven-book | 152 passed on the original book. Timing baseline. |
| `magic-objects-headless-ea48f8a60c234b9882d016b893720aff` | souls | 45 passed. Recast, lost acknowledgment and a single capture outcome. |
| `magic-counter-headless-f0c40930a6984ea797b15ed77c2857e3` | interception | Invalidated when recall.gd changed during execution. Reran with stable inputs. |
| `magic-counter-headless-b9de6e0ef51c452e9770504a5d85d26c` | interception | 67 passed. Returned bolt and absorption. |
| `launch-audit-headless-428d2aa5b56d439cba92c6ccc433f0a1` | stock | Expected inventory mismatch. 39,776 → 40,008 records reconciled above. |
| `magic-utility-headless-b222e40aa94b479e838dc441a031a885` | seven-book | Failed. Fixed dismissal during scrolling and the test clock guard. |
| `magic-utility-headless-4e1f79200f43486ebe432316a336539a` | seven-book | 186 passed after the input fixes. |
| `magic-selection-rendered-9477c5573b374bef8e28d9c5e61a58bf` | polish-small | Failed on obsolete 31-entry and initially blank expectations. Separated the empty-book case and checked the actual 45-entry book. |
| `magic-selection-rendered-8db7e7c086fe4ff4afb58acdb479e0a2` | polish-small | 43 passed. Four hover targets, inert clicks, focus, outside dismissal and healing. |
| `magic-utility-rendered-85866777af084ed18f3aee5cddcea7f7` | seven-book | 208 passed including the custom icon. |
| `magic-objects-rendered-2a7d4e8d895d4c3399d130463a0a79d2` | soul-empty | 48 passed, but the image clipped the result. Corrected HUD height and added a visibility check. |
| `magic-counter-headless-6b1bbd3a45784c7bb81aaaf8fb04c870` | removal | 34 passed. External paid removal success and failure. |
| `magic-objects-headless-10242402da334102b6f6df74ad7882f0` | items | 45 passed. Creation result and expiry. |
| `magic-utility-headless-175d5ad85e86405dbb321c3aff18f572` | seven-defense / seven-corpse | 104 passed for dispelling, resistance, immunity and lethal capture. 15 passed in a separate restore reader. |
| `magic-objects-rendered-d0653e40b52a4cc5b71b88f438b857f9` | soul-empty | Corrected image. Measurement before draw failed and was moved after draw. |
| `magic-objects-rendered-5dbf21f5c15e42f89bf1ee87574b758d` | soul-empty | 51 passed. Both lines visible, including “The creature survives.” |
| `magic-selection-rendered-898976ab325747a0a7984af01dc695c7` | polish-mod | 45 passed. Package frame, locale, loose override, literal braces, reordered quote, scrolling and a supplied HUD outcome. |
| `magic-utility-headless-80c067054f6f4c43b5b77f80315e15a2` | seven-mod | 27 passed. NPC Shadow, label and description overrides, price, defense priority and expiry. |
| `magic-objects-rendered-4237b9b431804da1a7f278a8618507fc` | billing | 44 passed. Failed 0 of 1 outcome, payment retries, opening and batch costs and 64-item limit. |
| `magic-selection-rendered-9922179526ac402db5f92a0587cab89a` | polish | 75 passed. One and three panels, fourth component overflow, confirmations, scroll and keyboard. |
| `magic-utility-headless-6f8fb198d5a34362885fc22e4968fe09` | seven-book | Expanded case caught a missing optional field in periodic health feedback. Corrected the HUD read. |
| `magic-utility-headless-0b096d5da7be4de5a99169fd8f4383f2` | seven-book | 220 passed. Full-health regeneration, quiet extension, staggered detectors, formulas, icons and manual selection. |
| `magic-utility-rendered-864df999313748cf97f9ded632c6cd98` | seven-book | 240 passed including rendered controls and warning state. |
| `launch-audit-headless-7ac8e159c5864c75bfd4936c5486bd1c` | stock | 11 passed. Reviewed and observed counts agree at 70 domains, 88 resources and 40,008 records. |

Later runs supersede the same earlier stage. Final seven-book checks exercised the corrected periodic Health result. Its optional field does not change explicit one-shot results, cast delivery, choice commitment, package lookup, inspection or restore. Earlier unaffected observations stand for those paths. The package HUD case injects the result at the HUD boundary. The separate soul checks cover actual outcomes. The malformed signature case exercises the text adapter in isolation.

After child exits, checked only these 24 directories. Removed 97 reproducible shader and launch cache files (75,837,800 logical bytes) in addition to the launch wrapper's own compaction. Retained 16,899,674 logical bytes including inputs, reports, logs and captures. No copied build or global storage scan.

### Remaining limits

The comparison uses pinned DFU sources and local Godot renders. Live Unity side-by-side matching, synchronized sound comparison, every translation, every effect permutation and every in-flight restore path remain unverified. This work does not qualify additional spells, mod packs, saves or platforms. Broader regression and integration checks, performance sweeps, comprehensive qualification and Windows debug and release exports are **deferred, awaiting explicit user instruction and authorization**. IMP-033, IMP-034, IMP-058, PH and M3 remain open.
