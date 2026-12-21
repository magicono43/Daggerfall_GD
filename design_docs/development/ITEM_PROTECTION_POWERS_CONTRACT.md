# Equipment protection and power participants — IMP-018 Increment 2

**PH-27 / PH-14, 2026-12-21.** By user decision, the former Identify prerequisite
for Used powers is superseded. The optional `loot-v1` magic-power field
`require_identification` is boolean, defaults to false and applies only
to a profile with a Used member. Authority, readiness and native source
validation share the effective profile. A condition payment grants no
knowledge. A missing or refused candle power never toggles the light.
See the [quick-use evidence](evidence/PH-27-QUICK-USE-2026-12-21.md).

## PH regular magic integration, 2026-12-20

The [regular power inventory](evidence/PH-REGULAR-MAGIC-2026-12-20.md)
extends the historical scope below. The per-unit enchantment is distinct
from optional powers on a mapping. One base can yield several different
enchantments or an ordinary item. ITEM resolves the unit's profile through
its locked DATA ticket. MAGIC's equipment participant prepares the outgoing
and incoming continuous contributions together. No other requester can
declare an arbitrary equipped spell by passing a profile name.

For a burning enchanted candle, ITEM notifies MAGIC of successive fuel
updates on that unit. An unchanged, unpaid selection can follow just that
revision step during aim or wind-up. Exhaustion clears that selection.
The normal source, access and cost checks still apply before release.
An independently released effect no longer needs its candle. See the
[combined item and casting check](evidence/PH-SPECIAL-LOOT-2026-12-20.md#mod-review-and-repairs).

Admission checks the full possible magnitude before charging. An accepted
equip commits the item and any activation fee together. MAGIC assigns the
initial roll at delivery, retains unfinished work for that equipment
transition and publishes the resulting numeric projection to CHAR. A direct
slot adjustment keeps the active contribution. A true removal freezes the
held level, power and maintenance phases on that one item. Unequip,
displacement and break remove the departing source only. Calendar maintenance
uses the existing MAGIC deadlines. Reconstruction validates the exact active
source against ITEM's arrangement and CHAR's contributions without another
equip, callback or roll. Absorption eligibility remains a countermagic query.

See [condition payments](ITEM_CONDITION_CONTRACT.md#ph-regular-power-payments-2026-12-20).
This extension covers the supported regular profiles. Other power providers,
artifact lifecycles and generic enchanting stay under their parent gates.

**2026-11-28 Increment 3:** [Condition lifecycle contract](ITEM_CONDITION_CONTRACT.md) adds checked resources, explicit profiles, phased break cleanup, material-max clamp and controlled owner reconstruction. Native equipment/condition SAVE and real gameplay providers remain gated. Earlier increment limitations below retain their historical scope.

Extends [equipment admission](ITEM_EQUIPMENT_CONTRACT.md), ITEM-012 and
RULE-013. ITEM owns possessions/bindings and retained coordination; DATA owns
resolved profiles; CHAR owns the resulting physical protection projection;
MAGIC participants own power eligibility, suppression, resources and lifetimes.
CORE owns scoped gates. No default successful MAGIC participant is installed.

## Published profiles

`item.equipment:profiles`, `item-equipment-v1`, keeps normal add/replace/patch,
package then captured loose precedence, candidate validation and atomic publication.
Every item mapping now requires `protection`, including explicitly nonprotective
items. Older whole-record replacements must supply this dependency; incomplete
profiles fail publication instead of silently granting zero armor. Small patches
inherit the original field. Stable construction/layout/item identities are unchanged.

`protection.json` publishes one `protection-policy` and 105 explicit source profiles.
A source profile has schema, kind `protection`, provenance, unique `coverage`,
`dependencies: [category, material]`, and bounded signed `values[category][material]`.
Body identities are head, right-arm, left-arm, chest, hands, legs and feet.
Every admitted mapping category/material pair must resolve. Names/appearance,
slot occupancy and draw order cannot establish protection. Numeric inputs are
integers in ±1,000,000; layouts bound source count to 256 distinct occupied items.
Condition does not scale protection. Unsupported dependencies need a new validated
owner profile, not a hidden interpretation of these fields.

The policy declares signed `base`, physical `composition` (`sum` or `lowest`),
positive `display_divisor`, schema/kind/provenance. Composition is global for the
current physical equipment set; it is not a general magical modifier stacking rule.
`sum` starts each part at base and adds each source once. `lowest` selects the
lowest of base and each base-plus-contribution. Mods explicitly replace the policy.

## Stock source choice

Under PROJECT-DATA-D01, adopt the pinned DFU 1.1.1 native-character baseline:
base 100, **physical sum**, and signed negative armor contributions. This selects
the observed physical armor/shield/eligible-footwear combination deliberately;
it does not adopt universal additive MAGIC protection or damage reduction.

- Cuirass→chest, gauntlets→hands, greaves→legs, pauldrons→their named arms,
  helm→head, armor boots→feet, from `GetBodyPartForEquipSlot` and explicit templates.
- Leather −15; chain −30; plate iron −35, steel/silver −45, elven −55,
  dwarven −65, mithril/adamantium −75, ebony −85, orcish −95, daedric −105.
- Buckler −5 on left-arm/hands; round −10 and kite −15 on left-arm/hands/legs;
  tower −20 on head/left-arm/hands/legs. Shield material does not alter these values.
- Clothing templates 147–149 and 186–188 protect feet by −15. DFU clothing creation
  leaves native material 0, interpreted as Leather by `GetMaterialArmorValue`.
  The native profile states this value explicitly without assigning clothing a
  false physical material. Other supported clothing/weapons have explicit zero
  values and empty coverage. Unreachable category/material cross-pairs are zero;
  construction still rejects those pairs before equipment.

The [stock footwear conflict](ITEM_EQUIPMENT_CONTRACT.md#requester-and-request-contract)
keeps armor boots and all clothing footwear mutually exclusive, including
zero-protection sandals. Equipping shoes in place of boots removes the
boot source and leaves the shoes' own −15. A placement override allowing
both retains their separate contributions under the same composition policy.

Evidence: pinned `Assets/Scripts/Game/Items/DaggerfallUnityItem.cs`
(`GetMaterialArmorValue`, shield methods and `SetItem`), `ItemEnums.cs`,
`ItemBuilder.cs` clothing constructors, `Game/Entities/DaggerfallEntity.cs`
`UpdateEquippedArmorValues`, `Game/Player/CharacterDocument.cs` base initialization,
and `Game/UserInterface/PaperDoll.cs` label conversion/positions. Static source
evidence, not original-executable parity. DFU MIT attribution remains in
`main_project/content/items/DFU_LICENSE.txt`; source files remain read-only.

Intentional differences: rebuild by stable source, no incremental add/subtract,
no legacy signed-byte wrapping, no artifact inference for unsupported artifact
instances, no condition curve, no mod armor inferred from appearance. Future
artifact/state-dependent profiles must declare their actual dependencies.

## Transition phases and recovery

Preparation assembles the bounded equipped source set from actual ITEM records
plus the complete candidate. A multi-slot item contributes once by typed item ID.
Singleton allocation replaces pending source identity before completion delivery.
Power admission and existing timing/removal admission are pure. Rejection preserves
all prior bindings, physical properties, protection and power state.

After owned ITEM commitment, retain input/outcome/transition, session/actor/item/
operation identity, `powers_delivered`, `protection_delivered`, final delivery,
and the outstanding scoped gate. Delivery order is MAGIC sources, CHAR protection,
then existing equipment timing/interruption participant. Simulation/input remain
gated and CHAR projection returns `recovery_required` until all acknowledge.
Successful phases are skipped on retry. Providers must retain idempotent outcomes
by session/operation, including a lost acknowledgment after their own commitment.
CHAR publication replaces the complete source projection, so its own lost
acknowledgment cannot accumulate protection. Final pending state clears before
releasing the scoped gate; retired callbacks cannot republish it.

`actors.protection.projection(session, actor)` supplies detached signed physical
values, source facts, policy and equipment revision. It checks narrow read-only
ITEM status rather than reading ITEM private storage. A genuinely empty arrangement
can project the published base; missing reconstruction for a nonempty arrangement
fails explicitly. Generic actor stat contributions are not repurposed as armor.

## Required power participants

Trusted composition declares provider IDs before DATA preparation with
`declare_item_power_provider`. Item mappings optionally declare `powers`, each
with unique `id`, declared `provider`, `readiness` (`equipped` or `ready`) and
`reactivation: genuine-cycle`. Ordinary equipped powers do not depend on attack
preparation. A ready power needs actual readiness facts from its participant.
No ready/drawn state is manufactured by ITEM or UI.

The actual requester binding includes `power_providers` and typed one-Dictionary
`equipment_powers_prepare` / `equipment_powers_complete` methods. Missing or
unbound required participants fail admission. The transition carries all desired
actor sources/powers, outgoing/incoming source identities and actual operation.
Participants preserve suppression, item-owned charges/cooldowns/expiry, scoped
dispel, and released-effect lifetimes. Removing a source cannot cancel unrelated
released effects. No stock enchantments, casting families or dispel gameplay UI
are introduced. The maintained fixture uses an explicitly controlled MAGIC owner.

## Refresh and owner reconstruction

`equipment.reconcile(requester, request)` takes session/context/request/actor/
inventory/layout/equipment_revision. It uses the same lock, retained operation
namespace, freshness fences, phased delivery and gates. Its action is `reconcile`;
it performs no fresh equip, shield selection, sound or timing delivery.

Optional `source_change: {id, revision, provider}` requires an explicitly composed
`property_provider` and typed `equipment_source_prepare`. The caller cannot supply
a material. The authorizing owner returns `{ok:true, material}` or rejection.
ITEM validates current identity, equipment revision, access, construction formulas,
actual career admission, protection/power dependencies and collection/capacity
admission before committing. This narrow version supports material changes;
it preserves current condition, quantity, custody, identity and semantic resources,
and derives default material appearance/value/weight/max condition through existing
construction. A change needing condition conversion rejects rather than repair,
clamp or refill. Other transformation/enchantment/condition owners remain explicit
provider integrations; no player transmutation feature is granted by this interface.

`retention(requester, context)` returns `equipment-contributions-v1`: actor,
layout, committed revision/items, locked content identity, provider-owned state,
and any retained pending transition including completed phases. Power retention
uses `equipment_powers_capture`, including when a pending removal removed the last
active power. Capture is locked, detached and session-checked.

Reconcile can receive `retained` for checked contribution reconstruction against
already reconstructed bindings. It checks exact actor/layout/content/revision/
binding compatibility, requires pure `equipment_powers_reconstruct_prepare`, then
idempotent `equipment_powers_reconstruct` under its gate, and rebuilds CHAR from
actual sources. Controlled cold participants verify no activation/recharge and
preserved suppression/resources/expiry/receipts. A retained pending transition
cannot be loaded through this limited interface: `unsupported_equipment_restore`.
Real ITEM persistence capture/restore remains gated; there is no empty successful
equipment restore and no native-SAVE claim. Full cross-session object/binding/
provider reconstruction remains IMP-023/034/058 and the applicable MAGIC-027 owner.

## Presentation and remaining integrations

The classic paper doll presents only qualified CHAR physical values using
`(base - value) / display_divisor`, truncating toward zero. Replaceable
`paperdoll.protection_labels` gives the seven native positions. Pending/unqualified
projections show no fabricated labels. Labels ignore mouse input; existing layered
hits, keyboard/controller focus, hover text, compact grids and actions are preserved.
The renderer does not calculate authoritative protection or grant powers.

Increment 3 condition/break/repair; IMP-019/041 combat; real MAGIC admission,
readiness, dispel and restoration; fresh-start/room/ground/wagon/ECON; native SAVE;
combined regressions/Windows exports and M2 acceptance remain open. Controlled
round-trips establish these interfaces only. User acceptance is separate.
