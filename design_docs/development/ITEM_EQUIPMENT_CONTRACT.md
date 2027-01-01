**2027-01-01 · [Playtest X](evidence/M3-PLAYTEST-02-X-2027-01-01.md).**
`attack_sources` keeps the explicit natural identity at index zero.
When both hands offer a usable weapon, the layout's right hand precedes
the left regardless of possession IDs. A single usable weapon retains
its own identity. ITEM exposes the choices and current equipment revision.
NPC selects an offered identity and COMBAT applies the [physical
policy](PHYSICAL_SETTLEMENT_CONTRACT.md). Player hand selection is unchanged.

**PH-14 / PH-22, 2026-12-22.** The [item display checks](evidence/PH-22-PRESENTATION-POLISH-2026-12-22.md)
cover the shared hover and Info text. Expand `%wdm` from the physical weapon
profile and its material adjustment and `%mod` from the signed contribution
and the same `protection-policy.display_divisor` as the paper doll. Omit these
lines and exact worth for unidentified enchantments. Stack weight and worth
use the inspected quantity. A readable book can supply `%bt` and `%ba` from
the selected edition. The optional `item-info.records.book` selector defaults
to TEXT.RSC 1009. Existing five-selector policies remain valid. The Spellbook
falls back to its resolved world texture when it has no explicit visual.
The changes are projections of existing ITEM and DATA facts.

**PH-27 / PH-14, 2026-12-21.** Both Inventory and G now permit trying an unidentified
Used power by default under the user's clarification. Its base label and
physical condition are visible. Preserve per-unit knowledge, conceal material
and value and filter on known magic. Inventory Use toggles a Holy Candle.
Right-click in Use mode and G explicitly request its enchantment.
See the [quick-use evidence](evidence/PH-27-QUICK-USE-2026-12-21.md).

**PH-08 / PH-14, 2026-12-21.** See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
The equipped melee weapon projection includes a detached coating and
actual slot only when present. The right-hand restriction is for starting
gear. Either legal attack hand can use a recovered dose. ITEM checks the
current link and revisions on reservation and settlement. Mutation changes
the possession and container revisions. Subsequent wear, breakage and
power payments keep their own checks and revisions.

**Current weapon reads, 2026-12-17.** An attack requesting only its captured
weapon may look up that equipped possession directly. Validate scope,
availability, pending work, original identity, current role and condition
on every call. Return detached current facts. Coverage requests still
inspect the full set for protection and conflicting equipment. See the
[player attack checks](evidence/PH-PLAYER-HIT-2026-12-17.md).

**2026-12-05 PH-15 C2:** PH-15 C2 adds validated ordinary weapon material text/disclosure and narrow ITEM art facts. See [weapon material presentation](WEAPON_MATERIAL_PRESENTATION_CONTRACT.md); no identification service or mechanical redefinition is introduced.

**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

# ITEM equipment admission and stock inventory v1

**M2 P2 integration, 2026-12-02:** P2 binds the ordinary stock view to an ITEM-owned empty collection and revision-one stock arrangement before fresh reveal; native completion restores that same saved arrangement and derives protection through the existing owner. The authored actor now selects existing `classic-00` portrait art so both paths compose a real paper doll. No starting gear or fake combat preparation is introduced. See the
[P2 owner contract](M2_WALKING_PERSISTENCE_CONTRACT.md) for compatibility and the linked focused evidence.
This extends the accepted component scope without accepting IMP-024/M2 or
authorizing comprehensive checks/exports. Historical limitations below retain
their original delivery scope.

**IMP-023 Increment 2:** The [native owner contract](SAVE_NATIVE_OWNER_CONTRACT.md)
adds exact settled equipment arrangements and completed delivery receipts through
actual CHAR/NPC requester binding. Hydration cannot run acquisition, grants or
equipment transitions. Required powers and bow reconciliation remain gated;
derived protection and final playable service readiness remain Increment 3.

**IMP-019 Increment 1:** A real, independently composed COMBAT participant joins
the existing retained prepare/complete boundary for the declared player. ITEM
projects actual source/hand facts; COMBAT validates and accumulates outgoing plus
incoming per-hand preparation once per committed transition. Existing custody,
MAGIC/protection and requester obligations remain required. Bow mappings can
declare application versus authored hand policy; native saved-equipment
reconciliation remains pending. See the
[player admission contract](PLAYER_ATTACK_TIMING_CONTRACT.md).

**2026-11-28 Increment 3:** [Condition lifecycle contract](ITEM_CONDITION_CONTRACT.md) adds checked resources, explicit profiles, phased break cleanup, material-max clamp and controlled owner reconstruction. Native equipment/condition SAVE and real gameplay providers remain gated. Earlier increment limitations below retain their historical scope.

**2026-11-28 Increment 2:** [Protection and power participant contract](ITEM_PROTECTION_POWERS_CONTRACT.md)
extends the retained lifecycle with explicit physical profiles, CHAR projections,
source-power admission/delivery, checked refresh/material reconciliation and
owner contribution retention/reconstruction. Earlier Increment-1 limitations
below retain their historical scope. Real MAGIC/combat/native equipment SAVE
and Increment 3 remain gated; see the Increment-2 execution evidence.

**2026-11-28 quantity presentation:** Carry text uses resolved ITEM load / maximum
in white. Stack counts use bottom-right compact FONT0003. The shared parchment
LineEdit prompt preserves exact/All/Fit and cancellation, validates raw numeric
input/paste, and retains the original owner revisions and operation identity on
rejection. Parent repaint updates only UI generation. See
[quantity evidence](evidence/IMP-018-INVENTORY-QUANTITY-2026-11-28.md).

**2026-11-28 hover-panel refinement:** The classic skin omits supplemental
MOVE/QTY buttons; Remove supplies transfer, and item right-click/Ctrl-click,
Shift+F10/Menu and spare controller X retain quantity access. Native customized
views retain their action buttons. The last accessible hovered item uses scaled
FONT0003 and compact labeled physical text. Optional replaceable condition-display
bands preserve legacy percentage fallback. See
[hover evidence](evidence/IMP-018-INVENTORY-HOVER-2026-11-28.md).

**2026-11-28 hand/scroll refinement:** Normal review keeps stock main-hand-first
placement; reversed dagger ordering remains confined to mod qualification.
Empty accessory buttons only submit the click sound. Optional paper-doll
`hand_order` reorders occupied hand layers and hit ownership within existing draw
positions; stock draws off-hand last, legacy records retain source ordering. See
[hand/scroll evidence](evidence/IMP-018-INVENTORY-HANDS-2026-11-28.md).

**2026-11-28 action correction:** Remove transfers grid items; Equip toggles worn
paper-doll/accessory targets. Remote Equip accepts optional `source:{context,
inventory}` for a distinct accessible collection and commits one-unit pickup and
equipment together through existing capacity/admission/receipt boundaries. It
never bypasses restrictions or source access. Info expands disclosed physical
fields from replaceable `item-info` TEXT.RSC selectors into the shared parchment
notice; unsupported gameplay macro lines are omitted. See
[action evidence](evidence/IMP-018-INVENTORY-ACTIONS-2026-11-28.md).

**[Playtest J, December 30](evidence/M3-PLAYTEST-01-J-2026-12-30.md).**
Info measures the resolved smart-wrapped Label at full interior width before
the first container sort. Center the parchment in 22-pixel tiles from 132×44
through 308×176 with ten logical pixels per edge and space for the shadow.
Only vertical overflow reserves the native bar and reflows at the narrower
width. The thumb, wheel, keyboard and unassigned D-pad up/down scroll within
the message. Confirm, Back and click-away retain the current dismissal or
recipe sequence. The alternate frame keeps the full inspection in the
popup so the inline status cannot push it off screen. Dismissal restores
the item, mode and pane position. The view owns all temporary controls.
No inspection state enters SAVE. Compact hover and Read remain separate.

**2026-11-28 inventory refinements:** Stock view adds replaceable inventory options for equipped visibility, All availability and default category; legacy complete v1 replacements retain their former defaults. Published equip-sounds mappings feed post-commit replacement-aware audio. Nonmaterial armor categories require explicit materials.none bindings before publication. See [refinement evidence](evidence/IMP-018-INVENTORY-REFINEMENTS-2026-11-28.md).

**2026-11-28 paper-doll extension:** The stock native body/head/background and
equipment compositor now consumes the actual CHAR identity and committed ITEM
bindings. DATA owns its replaceable presentation configuration; pixel hits and
keyboard/controller targets reuse stock owner requests. Protection/MAGIC/SAVE
readiness is unchanged. See the [paper-doll contract](ITEM_PAPERDOLL_CONTRACT.md)
and [delivery evidence](evidence/IMP-018-PAPERDOLL-POLISH-2026-11-28.md).

**2026-11-28 presentation extension:** The default stock definition now uses the
classic 4:3 frame, enhanced 2×8 inventory grids, classic inventory thumbnails and
IMP-015 click/notice resources. Customized labels/order/metrics/accent or missing
optional art retain the existing data-driven native view. Actor-specific paper
doll composition remains open. Owner interfaces and equipment readiness are
unchanged. See [first window-polish evidence](evidence/IMP-018-INVENTORY-WINDOW-POLISH-2026-11-28.md).

IMP-018 Increment 1 extends the accepted IMP-017 possession authority with
`core.items.equipment`. It does not implement protection/power derivation,
condition settlement, combat, starting grants or native equipment restore.
See the [increment evidence](evidence/IMP-018-increment-1-2026-11-28.md).

## Definitions and identity

`item.equipment:profiles` uses `item-equipment-v1` and the ordinary DATA/MOD
add, whole-resource replace, and record patch operations. Shipped definitions,
resolved enabled packages, then captured loose overrides retain the existing
precedence and provenance. A failed effective composition publishes nothing.
Use **patch**, rather than replacing a resource with one record, for a small edit.

**Mod review repair, 2026-11-28:** Effective composition requires `stock-view`
(kind `view`) and `protection-policy` (kind `protection-policy`), even when a
whole-resource replacement removes all item/protection profiles. Missing or
wrong-kind service records reject before content publication, with their stable
resource/record IDs in diagnostics. This does not require a stock layout, fixed
slot/item count, optional paper-doll definitions or equip sounds. Remaining item
profiles still require their declared layout, condition, protection and restriction
references. Complete replacements and small inheriting patches remain supported.

The shipped resource has one `stock` layout, 105 item mappings for the supported
construction subset, and `stock-view`. The layout has 26 named slots, including
paired amulets, bracelets, rings, bracers, marks, crystals and cloaks. The owner
and view consume declared slots; neither assumes that count. Unconstructible
jewellery/gem grants are not manufactured to populate the accessory controls.
Ordinary arrows have no stock equipment mapping. A supported explicit mod profile
is necessary to add an equipment arrangement for them.

Layout slots have a stable key plus `label`, `region` (`body` or `accessory`) and
`hand` (`none`, `left`, `right`). Additional hands reject without a supported
combat policy. Presentation labels and order do not establish permission.

An item mapping's key is `<layout>-<construction-profile>`. It declares:

- `profile`, `layout`, and ordered `placements`. Each placement has an anchor
  `slot`, a nonempty complete `reserves` set including its anchor, and explicit
  additional `conflicts`. Every referenced slot must exist.
- `hand_role`: none, weapon, shield, two-handed or bow. Hand roles need a declared
  hand anchor. Stock two-handed/default-bow mappings reserve both hands; this does
  not select the attack hand or authorize an additional attack source.
- `durability`: durable or explicitly non-durable. Durable zero condition or a
  missing positive maximum rejects admission; a non-durable profile is distinct.
- Common `restrictions` plus explicit construction `categories` and `materials`
  maps to stable career trait keys. `none` represents an absent physical material.
  An added material/category requires its own map; it gains no permission from a
  display name, source ordinal, raw bit shift or a new construction coefficient.
  Only supported `forbidden_…` career restriction families are admitted, and
  every mapped restriction must resolve in the published
  `char.career:policy#stock.traits` registry; unknown/typo keys reject the complete
  candidate instead of silently becoming ineffective restrictions. The delivered
  ordinary composition supplies that CHAR career-policy dependency.
- Schema/provenance, and optional declared removal compatibility described below.

Imported career bits are interpreted once by
`preset_career.equipment_restrictions`, shared with creation disclosure. CHAR's
`equipment_projection(session, actor)` returns only actor/content/revision,
career identity and actual preset or captured custom-career restrictions. ITEM
does not copy CHAR retention or use appearance to infer race/gender admission.
Restriction publication applies to future admission. Ordinary career prohibitions
do not veto unequip; no runtime career transformation is introduced here.

## Requester and request contract

An existing collection requester context may add:

```text
equipment: {
  contract: "equipment-transition-v1", actor, layout, provider,
  removal_providers: [optional explicitly supported provider keys]
}
```

CORE binds the actual ready requester and weak session lifetime. Exactly one
equipment inventory context per actor is admitted. The participant implements
typed synchronous `equipment_prepare(Dictionary) -> Dictionary` and
`equipment_complete(Dictionary) -> Dictionary`. Missing/malformed methods reject
binding; there is no always-success production participant. The requester still
implements IMP-017's collection state, admission, time and revision interfaces.

`execute(requester, request)` requires exactly the supported fields:
`session`, `context`, `request`, `action` (equip/unequip), `actor`, typed
`inventory` container ID, `layout`, typed item `id`, `item_revision`,
`equipment_revision`, `slot` (empty means automatic for equip), and explicit
boolean `displace`. Equipment is a reference to inventory-owned possessions,
never a second custody store. Access must resolve the actual actor/context and
current collection membership.

Explicit incompatible slots reject. Automatic placement uses declared order,
preferring a completely open compatible placement; if none is open, the first
declared arrangement requires displacement permission. UI sorting is irrelevant.
Free-option selection and outgoing-plan construction use the same direct/reverse
conflict predicate: an incumbent can exclude a candidate's reserved slot without
reserving that slot itself. Such an option is not free merely because the slot
is unoccupied. The current item's own outgoing binding is excluded from competing
occupancy; existing valid automatic requests remain explicit no-ops.
The plan resolves direct conflicts, reverse conflicts and complete outgoing
multi-slot items. Forbid-displacement protects every other affected item.

**Stock cloak and footwear placements, 2026-12-20.** Under
[ITEM-010-D03/D04](../design/systems/ITEM/ITEM-010.md), both cloak styles
in both clothing groups declare `cloak-second` (outer), then `cloak-first`
(inner). With no opening the outer cloak is displaced if permitted.
Removing either cloak leaves the other binding untouched. Footwear reserves
`shoes` and excludes `feet`, the armor boot anchor. Either equip direction
therefore replaces the incumbent under the same permission and protection
transition. The separate stable anchors remain available for explicit
requests and custom layouts. See [mod examples](../../main_project/content/items/LOOT_PROVENANCE.md#cloak-order-and-footwear-conflicts)
and [targeted evidence](evidence/PH-CLOAK-FOOTWEAR-2026-12-20.md).

Equip separates exactly one supported homogeneous per-unit unit when necessary,
using IMP-017's state validation, admission, allocator and owned collection commit.
The original remainder keeps its identity; the singleton gets a fresh identity
of the same category. Unsupported separation rejects before allocation. Displaced
items retain their inventory custody, identity and physical/semantic state.
Unequip releases the whole item arrangement. A valid same-arrangement equip is a
retained explicit no-op with no new split, timing, participant activation or sound.

The shared ITEM operation lock prevents requester/provider reentry across
construction, collections, equipment and tender. While delivery is outstanding, operation identities prevent conflicts and exact
retries return the assigned outcome. Player preparation transition deduplication
is released when ITEM confirms delivery. Other legacy ITEM request-ledger paths
are not newly qualified by this cleanup or templates for permanent history;
changed-input retries conflict. Stale item, arrangement, actor, session or
provider revisions reject before owned commitment. Equipment's final freshness
fence follows all capacity callbacks without changing tender's guard ordering.

## Transition, timing and removal participation

Preparation is pure and receives a detached versioned plan containing actual
actor/inventory/session/operation/provider identity, complete outgoing references,
the incoming record (including an explicit pending separation identity where
needed), placement, hand role, actor revision and declared removal requirements.
An actual shield equip reports the opposite hand as `initial_hand_selection`;
other changes report `unchanged`. No-op, refresh and restore do not report a new
shield selection. Equipment occupancy and attack-hand/source selection remain
different facts.

Successful preparation must return `contract: equipment-transition-v1` and
explicit left/right timing contributions, each containing bounded nonnegative
integer `outgoing_ms` and `incoming_ms`. There is no implicit zero duration and
no indexing of weapon timing tables with shields/clothing. The controlled
fixture's 17/23 and 19/29 ms are **test inputs, not gameplay timings**.
Real preparation accumulation/progress, cancellation and attack provenance remain
COMBAT-002/IMP-019/041 obligations. Protection/powers remain Increment 2 and the
real MAGIC/CHAR owner integrations.

Owned collection publication and complete slot bindings commit without callbacks
between them. The receipt and outstanding delivery are retained before scoped
CORE recovery gates and participant acknowledgment. Failed acknowledgment returns
the committed outcome with `equipment-participant-acknowledgment`; dependent
gameplay is gated. Retry delivers only that same completion. Participants must
acknowledge idempotently by session/operation, including a lost response after
their own commitment. New equipment changes for that actor remain blocked until
acknowledgment; successful recovery releases only its own gate.

Mods may declare removal providers before DATA preparation through
`declare_item_removal_provider`. A mapping can select:

```text
removal: { provider, forced: "recovery-required", feedback: "resisted" }
```

The current requester must explicitly bind that provider in `removal_providers`.
Its composed preparation participant admits or vetoes the outgoing plan. The
controlled curse example qualifies that interface; no vanilla curse, discovery,
cure or freely available override flag is introduced. Public veto feedback is
normalized and cannot echo hidden provider metadata. `forced_removal_status`
reports required recovery for break, expiry, form-change or source-loss; their
actual lifecycle owners are not delivered in this increment. No forced operation
silently bypasses a voluntary veto or removes part of a multi-slot arrangement.

## Stock UI and supported customization

**PH-14 / PH-18, 2026-12-21.** [Carried lights](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md)
use no hand slot. Local Equip and Use share the physical toggle. Oil uses
Use only. Capture the usual current target plus the player inventory binding
and DATA content ticket. The selector consumes a disclosed page through
the selected quick-use surface. Only the shell can redeem its current
one-shot assignment. The underlying Inventory remains mounted. Coverage
or replacement cancels the choice. The existing optional feedback method
remains supported and the stock view implements portable feedback timing.
Right-click in Use mode and G keep the separate Used power path.

The stable screen is `inventory`, with `inventory-quantity` as its child.
`session_shell.bind_inventory(requester, context)` accepts actual
`{session, context, actor, layout, inventory}` and optional
`remote: {context, inventory}`. It grants no possessions or access. The normal
inventory input action opens the same view used by the disposable review.
Rebinding while either inventory layer exists rejects. Fresh opening resets
mode/filter/selection; returning from a child preserves valid focus and scroll.

`stock-view` exposes named action labels, category labels, pane order, accent,
bounded minimum row height and optional `equipment_icon_margin`. This last
field is a finite 0–9 native pixels per edge in the classic carried and
remote grids for weapons, ammo, armor and clothing. Shipped margin 1 matches
DFU enhanced lists. Legacy view replacements without this option keep 1.5.
The icon remains centered with its aspect ratio and native size ceiling.
See [mod examples](../../main_project/content/items/LOOT_PROVENANCE.md#equipment-icon-sizing-and-colors)
and [focused checks](evidence/PH-EQUIPMENT-ICONS-2026-12-20.md).
Required Info/Equip/Remove/Transfer/Use/Quantity/Exit
actions and all five panes remain reachable. Slot targets come from the selected
layout. Stable control keys are `mode-<action>`, `filter-<category>`, `slot-<slot>`,
`item-<pane>-<category>-<number>`, `quantity` and `exit`. Presentation edits cannot
change ITEM admission. The optional `inventory.frame` AV target uses local classic
`INVE00I0.IMG`; classic `FONT0003.FNT` is used only for supported glyph strings,
with readable native controls/fallback. A labeled neutral mannequin is the
current fallback; actor-specific art composition and further icon/layout polish
remain open. No screenshot is represented as original-executable parity.

`stage_inventory_view(package, version, factory)` is the inventory-only
`inventory-view-v1` replacement registration. Before DATA preparation, a trusted
application composition can stage an unbound `(RefCounted) -> RefCounted` factory.
Existing MOD package/version/order checks admit the controlled registration;
the resolved DATA `provider` selects it. A view implements bind/open/active,
render/render_quantity, close/cancel_quantity and dispose with the stock opening
context, owner validation and scoped lifecycle contract. Unknown providers and
invalid factory declarations reject before publication. Failed creation/binding
retains the previous view and performs no owner action. This loads no executable
package code and does not close IMP-050/051's trust/runtime/export gates. The
original equipment fixture delegates to stock. The [PH-27
exercise](evidence/PH-27-PHYSICAL-SPELLBOOK-FOLLOWUP-2026-12-13.md) also uses
an independent Inventory with its own Use callbacks.

For `shell.use_inventory_item(requester, target)`, capture `render_generation`
from `shell.host.render_generation` and `window_generation` from
`shell.windows.context_generation` **when building the row**. Submit them
unchanged with `layer`, `session`, `actor`, `context`, `inventory`, typed `id`
and `item_revision`. A repaint or navigation expires that callback even if the
same item is still present. Local view generations remain useful for a view's
own internal changes. Only the shell can retry a live recovery from owner
facts. The optional `feedback_message` method is unnecessary for registration.

**IMP-023 native capability, 2026-12-01:** Ordinary registration remains valid for
views without native restoration. Native entry separately requires the typed
`bind_native(Object, Dictionary, Dictionary) -> Dictionary` method, without default
or variable arguments. The selected provider's unbound candidate is qualified
and disposed during preflight; no binding/owner request occurs then. The real UI
completion candidate is checked again and its binding result requires Boolean
`ok`. Unsupported views reject before replacement, while a late required factory
or binding failure follows SAVE cleanup/recovery. See the
[native completion contract](SAVE_COMPLETION_CONTRACT.md). This is trusted factory
qualification, not executable-package activation or a general ITEM mutation grant.

**Inventory refresh, 2026-12-21.** The four stock classic modes may switch
their highlights on the current surface without replacing its item callbacks.
Those callbacks read the mode on activation. Their original item, equipment,
session, render and window identities still govern admission. A tab change,
pending view refresh, feedback, quantity overlay, changed owner data or
changed presentation takes the normal repaint path. Native text layouts keep
their selected action labels. The UI compares ITEM's current operation serial
through `inventory_revision()` on mode presses. Even unsuccessful operations
or light progress can invalidate a row. This read grants no authority. The
comparison lives only with the painted view and expires on refresh, close,
retirement or disposal. No new SAVE state or mod field is required.
See the [measurements and cases](evidence/IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md).

The [Inventory mod review](evidence/INVENTORY-OPTIMIZATIONS-MOD-REVIEW-2026-12-21.md)
adds the requester's collection revision, live capacity and capacity provider
revision to this comparison. A mode press rechecks these through the current
owners. A changed or unavailable provider triggers the ordinary refresh.
The UI retains only comparison values. It does no idle polling.

Replacement sheets for the classic skin must include the native pixel
rectangles used by that skin. Minimum width × height is 320×200 for
`inventory.frame`, 320×140 for `inventory.selected` and 9×152 for
`inventory.arrows-green` and `inventory.arrows-red`. Extra pixels are
allowed. Crops keep their original coordinates. DATA checks a selected
export before publication. No stock image is required by this check.

**Large Inventory panes, 2026-12-21.** Above 64 matching items the stock
classic grid keeps the full scroll range and at most 26 item controls per
pane. The pane owns the filtered, detached collection projection until its
surface is replaced or closed. It supplies the current page and a small
margin for keyboard traversal. Scroll events before the next layout share
one update. An overlapping row keeps its binding. A reassigned control
releases the old handlers and decorations and gets a new item request.
Focused, hovered or pressed controls leaving the range are retired.
Press, right click, hover and focus callbacks verify their current
surface and binding even if a signal was queued before disconnection.
Inventory still checks item, equipment and context revisions on activation.
Selection can outlive a visible row. Neither the page nor its bindings enter
SAVE. See the [1,000-item comparison](evidence/IMP-018-INVENTORY-STRESS-2026-12-21.md).

**Inventory controls, 2026-12-20.** Optional `stock-view.carried_mode` selects
the standalone action (stock Equip). World loot selects Remove through the
existing interaction owner. Optional `doll_right_click` applies DFU's
Equip/Remove swap to the current occupied paper-doll hit only. It leaves
the chosen mode, quantity controls and captured identity checks intact.
Optional `equip_messages` supplies broken, class prohibition and unmapped
ammunition feedback after an ITEM rejection. The silent ammo default
applies only to a missing mapping for ammunition. An explicit mapping
still receives the usual checks. Complete older view replacements retain
Info, left-click only and previous owner feedback when fields are omitted.
See [examples](../../main_project/content/items/LOOT_PROVENANCE.md#inventory-actions-and-equipment-feedback)
and [focused checks](evidence/PH-EQUIP-ACTIONS-2026-12-20.md).

**World loot, 2026-12-20.** [Direct equipment](evidence/PH-LOOT-EQUIP-2026-12-20.md)
extends the remote source request to a [checked world lease](WORLD_RETRIEVAL_CONTRACT.md#direct-equipment-from-loot-2026-12-20).
The same placement, conflicts, displacement, capacity, preparation and
protection checks apply to the complete plan. Rejected equipment admission
changes no gear. The [loot refusal follow-up](evidence/PH-LOOT-REFUSALS-2026-12-20.md)
allows MOVE to request a checked one-unit pickup for broken or
class-prohibited items. This uses ordinary collection delivery, with
no displacement, power change, equip cue or preparation. Other failures
leave custody unchanged. Committed equipment delivery can resume by
exact receipt under the player context after the source pane closes.
No equip action is resubmitted. Settled custody and equipped references
use existing native snapshots.

**2026-12-31 · [Contextual loot](evidence/M3-PLAYTEST-02-U-2026-12-31.md).**
Resolve the current mode at activation and freeze the effective operation
for an explicit quantity prompt. Direct slot targeting cannot pick up
slotless loot. Missing mappings and denied equipment remain gear failures.
Plain jewelry can carry its equipped flag through contents validation.
The equipment owner and native join still require actual slot bindings.

Selection/focus/filter/mode/refresh are pure. Committed `[E]` markers and complete
equipment targets use stable item identity. Selecting a carried row and then an
empty equipment target in Equip mode requests that explicit slot. Old control
callbacks carry their rendered generation and window identity. Inspection shows
ordinary disclosed physical fields, never raw contents/bindings/curse metadata;
the Magic filter requires an explicit disclosed knowledge fact.
UI operation nonces also include the original CORE window-layer identity, so a
freshly rebound view cannot restart its local counter into another view's retained
operations. Actual native restore must preserve operation namespaces while
constructing fresh UI scopes; that participant is not delivered here.

Transfer requests the whole captured stack atomically; classic Remove supplies
that action. Quantity is a separate explicit action, reached in the classic skin
by item right-click, Ctrl-click in Remove mode, Shift+F10/Menu or spare controller
X. For an eligible single loot item with the shortcut enabled, right-click
swaps Remove and Equip for one click. Ctrl-right-click retains Quantity.
Native customized views retain Transfer/Quantity buttons. Exact/All are
atomic; fitting is explicit and reports the moved count and remainder. Outside
a move context, Quantity requests the supported collection split operation.
Prompts retain original identity/revision/source/destination/scope and action;
rejection preserves the draft, cancellation changes nothing, and an old response
cannot resolve a replacement prompt. No failed whole transfer opens a picker.
General Use asks ITEM to resolve the selected record. An admitted item without
an action returns `unsupported_use`. The stock classic and customized layouts
show the reason and block underlying controls until dismissal. An invalid
player binding fails separately with `stale_session`. The carried spellbook
route yields to the [learned selector](MAGIC_DEFINITIONS_SELECTION_CONTRACT.md).
Merchant/loot/service transactions are not supplied by the generic remote pane.

Requester-scoped window gates pause stock inventory. A supported no-UI-pause
profile keeps input ownership and independent focus/device/recovery gates. Session
retirement invalidates old UI and owner requests; focus restoration never acts.
Stock view sizing refreshes on host/window resize; the rendered fixture also
qualifies a smaller 960×600 window and retains its actual capture.

## Persistence and qualification limits

Capture explicitly rejects live equipment contexts, bindings or transition
receipts. Load preflight rejects an equipment context, equipped state or an
equipment state binding without the versioned equipment restore participant.
Existing IMP-017 controlled typed-reference tests do not reconstruct this owner.
This gate prevents silent omission of bindings/preparation/retained transitions.
Full equipment capture/restore and bow reconciliation remain named IMP-023 and
COMBAT/MAGIC joint obligations, not native SAVE readiness.

Maintained DEV-014 selection is `item-equipment` / `item-equipment-v1` through
independent headless/rendered commands. The exact assertion inventory is
`tests/item_equipment_inventory.json`. `tools/review_inventory.ps1` prepares a
fresh disposable controlled review without first running the full equipment
suite; `-SmokeTest` exercises the actual stock equip/remove controls and compacts
its copied build. Automated input is not physical mouse/keyboard/controller or
human visual acceptance. Broad regressions and exports remain the final IMP-018
checkpoint, except explicitly selected affected-boundary checks in the evidence.

## Effect links for equipped powers

IMP-058, December 28. ITEM supplies the chosen slot when preparing
continuous MAGIC contributions. A same-unit slot change updates the
dependent placement, with no additional activation or payment. A held
source keeps its roll, remaining four-minute maintenance interval,
six-hour reroll and simulated wear remainder on removal. Fifteen
simulated maintenance instants spend one unit of condition. Existing
independently released effects continue. An equipped absorption power
is a deterministic capability after eligible wards and career by
default. Only identified, currently equipped units provide labels.
SAVE matches actor, typed unit, condition, placement, resolved power,
component and source signature in both directions before readiness.
The [effect checks](evidence/IMP-058-DELIVERY-2026-12-28.md) use actual
Inventory requests following explicitly controlled grants.
