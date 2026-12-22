# PH-15 A1 ordinary armor and fresh-entry outfits

Authority: the issued [A1 assignment](handoffs/PH-15-A1-ARMOR-CATEGORIES-MATERIALS-PROMPT.md),
ITEM-001/003/010/012/013/019 and existing DATA, CORE, ITEM, CHAR and SAVE ownership.
This extends the accepted component owners within PH-15/22; it accepts no PH row,
parent or milestone. Execution results belong in the [A1 ledger](evidence/PH-15-A1-2026-12-05.md).

## Authored definitions and fresh selection

**PH-14 / PH-18, 2026-12-21.** [Portable lights](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md)
is the fourteenth named alternative, separate from the default. Its seven
entries include a steel dagger and neutral portable templates. The two
lanterns have individual identities. Identical oil entries can join under
the selected collection policy. Spellbook, soul container and 150 gold
use existing supplies and coins. No selection grants anything on load.

The existing PH scenario may declare `outfits`: at most sixteen distinct
`{id,label,kit}` choices. The existing `requirements.possessions` remains the
default weapon-material kit. Each outfit uses the existing sixteen-entry maximum;
the twelve bundled armor choices each contain twelve explicit possessions:
seven body pieces, one declared rotating shield family and four C1 steel weapons.
There is no catalog expansion or generation probability change.

Legacy four-field weapon entries remain valid. New entries declare `id`,
`profile`, `category`, `body`, `style`, and `material` only for material-bearing
construction. Leather/chain requests omit `material`; their ITEM record retains
the empty native material and equipment uses the authored `none` mapping.
Explicit style, body, category, equipment and material references validate before
candidate publication, including the actual scenario career's restrictions.
An explicit unsupported style rejects; no source clamping is adopted.

The [PH test fixture](../../main_project/tests/README.md#title-and-ph-fixtures)
can specify a fresh outfit by ID for the cave or a review route. The title
has no preset controls. CORE's selection captures content ticket, complete scenario record
digest, route and outfit identity. The provider rejects changed, stale, malformed
or missing choices before entry. It binds only the chosen kit's sorted distinct
template pool. The default remains the thirteen-item C2 weapon kit.

Initial placement is deterministic: every declared item starts carried in the
ordinary inventory, equipment starts empty. ITEM previews the whole kit before
allocating possessions and checks the prospective total with the actual capacity
owner before inserting any item. The existing construction, custody, equipment,
career, weight, actor attributes and capacity policies remain authoritative.
No repeat grant, live replacement or new character-creation framework is added.

## Display, appearance and cosmetics

`item.equipment:profiles#weapon-display` retains its published identity and kind.
Its optional `armor` section is required when armor construction consumers exist:
`profiles` maps armor IDs to explicit `ordinary-material` / `hidden-material`,
`categories` maps supported construction category IDs to literal text references,
and `format` references a typed `armor:string:plain|material:string:plain` format.
Armor reuses the existing shared `materials` labels. No second metal registry.
Nonmaterial armor uses its category label; material-bearing armor uses its
material label. Unlisted/hidden profiles retain the generic base template name.
Armor-only display records may leave weapon profiles/material labels empty when
they have no such consumers; unused weapon format text is not required. A reduced
equipment composition with no armor/weapon construction needs no display service.
Missing mappings/text that have real disclosed consumers still reject.
The [focused follow-up review](evidence/PH-15-A1-MOD-SUPPORT-REVIEW-2026-12-05.md)
refines this boundary: all-hidden/unlisted armor needs no unused category labels
or format text. Required labels must decode to nonblank literal text; a bare
record terminator is not a visible name. A normal terminal `record_end` remains
valid after literal authored text.

The bundled baseline discloses all eleven ordinary armor profiles, including
helms/shields. This intentionally differs from classic default material omission
and corresponds to the scope of DFU's explicit all-armor display option. It
confers no identification, secret, enchantment, artifact or curse knowledge.
Names, equipped controls, hover and Info consume the same facts. The classic
`%mat %arm` composite uses the localized long name, just like `%mat %wep`.
Macro expansion scans authored text once; inserted percent signs, braces, `%qua`
and unit words stay literal. Unit shortening applies only to authored template
text. Unsupported authored gameplay macros continue to omit their line.

The name cache adds category to profile/kind/material, retaining the existing
session/content-ticket/locale/generation epoch. It reads bounded point records;
no whole-catalog name lookup or new persistent presentation state is introduced.
The existing raw CSV import sidecar, text owner and font recovery remain in use.
Base names follow ITEM's resolved `definition.record`, allowing construction
profiles to reference independently identified base templates. This remains a
single point lookup; profile spelling does not determine base identity.

Existing construction and AV mappings supply all source geometry: category-specific
cuirass, greaves, pauldrons, gauntlets and boots; shared helm variants and shield
source shapes. Helms and shields do not acquire invented leather/chain geometry.
Body archive selection, encoded offsets, draw order, index-0 transparency and
independent index-255 erase mask remain the compositor contract. The one-handed
weapon right-record increment does not apply to armor/shields.

DFU's Chain/Unchanged/Silver aliases share numeric dye code 18. The existing
`classic-dye-v1` adapter follows DFU's actual `GetDyeColorTable` dispatch: only
source indices 112–127 receive that silver ramp; other bands remain intact.
Distinct native dye identities do not imply different unsupported source ramps.
The execution ledger records actual source-pixel counts and comparisons before
any claim about whether a particular leather/chain shape changes color.

Owned ordinary armor may change supported body/style/dye while equipped when
equipment and condition delivery are settled. Equipment confirms the current
source reference; ITEM changes only visual facts and its item revision. Identity,
condition, weight, value, category/material, custody, arrangement and CHAR
protection remain exact. No synthetic equipment lifecycle/refresh occurs.
Effect-bearing and unsupported state still rejects. Mechanical reconstruction
continues through existing authorized owner operations and pure rules.

## Native compatibility and lifetimes

The WORLD scenario native identity adds `outfit` only for a selected armor outfit.
Its definition digest uses that kit as the requirements' possessions and includes
the selected outfit field's DATA origin. Missing/changed selected content rejects
explicitly. Unselected outfit declarations do not alter the default scenario's
native identity; the prior default requirements and originating fields remain.
All other existing saved-content/provider fingerprints continue to apply.

Native completion resolves the saved outfit through current DATA before checking
the saved construction pool. It never reads a fresh outfit choice, reconstructs
the suit, regrants possessions, heals condition or reruns equipment transitions.
Current ITEM facts remain authoritative even when a saved outfit is no longer
worn or its items have moved within supported custody. No old-save migration.
Publication also checks that compatible material defaults and nonmaterial armor
category defaults belong to each consuming template's allowed dyes. Globally
declared dye support alone is insufficient. Existing supported codes and native
visual projections remain unchanged; invalid defaults reject during preparation.

| Record | Owner, purpose and consumers | Release condition |
| --- | --- | --- |
| Authored outfit/entry definitions | DATA; bounded fresh-entry choices for CORE, ITEM and UI | Locked content/run retirement |
| Title outfit ID | UI; next fresh-entry selection only | Changed choice or shell retirement; never saved as menu state |
| Captured selection/preparation | CORE/provider; validate exact content and deliver entry to domain owners | Successful binding/readiness, cancellation or failed operation cleanup |
| Whole-kit previews/capacity plan | ITEM; reject invalid/overweight entry before grants | Synchronous admission returns |
| Fresh inventory delivery | ITEM; supply admitted view/services to entry provider | View binding accepted or scope failure/retirement |
| Saved outfit identity | WORLD/SAVE; resolve the compatible captured construction pool | Saved branch/session lifetime; not a grant receipt |
| Current possessions/equipment/protection | ITEM/CHAR; actual gameplay facts and supported native restore | Existing custody, source-removal and owner lifetime rules |
| Name/icon/doll caches and glyph diagnostics | UI/AV; current rendering and controls | Existing epoch/control/content/session disposal |

Settled native capture restrictions remain: unsupported pending attacks,
deliveries/effects/providers still reject. No cumulative outfit/grant history,
dedup set, action journal or completed construction tree is added.

Comprehensive project/feature/mod/platform/performance matrices and all Windows
debug/release exports remain **deferred, awaiting explicit user instruction and
authorization**. Human appearance/feel review and actual PH/joint/SAVE/milestone
acceptance retain their separately recorded obligations.
